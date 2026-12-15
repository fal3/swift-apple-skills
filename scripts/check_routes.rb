#!/usr/bin/env ruby
# frozen_string_literal: true

require "digest"
require "json"
require "yaml"

module Routes
  ROOT = File.expand_path("..", __dir__)

  def self.suite
    catalog = {}
    labels = {}
    Dir[File.join(ROOT, "skills/*/SKILL.md")].sort.each do |path|
      meta = YAML.safe_load(File.read(path).split(/^---\s*$/, 3).fetch(1))
      name = meta.fetch("name")
      raise "Duplicate skill #{name}" if catalog.key?(name)

      catalog[name] = meta.fetch("description")
      source = File.read(File.join(File.dirname(path), "examples/prompts.md"))
      sections = source.split(/^##\s+(.+)$/).drop(1).each_slice(2).to_h
      { "Should activate" => true, "Should not activate" => false }.each do |title, positive|
        # A stable, documented subset. Select the first quoted bullet in each section.
        prompt = sections.fetch(title)[/^- "(.+)"\s*$/, 1]
        raise "#{name} needs a quoted prompt under #{title}" if !prompt || prompt.empty?

        id = Digest::SHA256.hexdigest(prompt)[0, 16]
        raise "Duplicate routing prompt for #{name}" if labels.key?(id)

        labels[id] = { "prompt" => prompt, "skill" => name, "positive" => positive }
      end
    end
    raise "Empty catalog" if catalog.empty?

    [catalog, labels.sort.to_h]
  end

  def self.export(catalog, labels)
    { "catalog" => catalog, "cases" => labels.map { |id, row| { "id" => id, "prompt" => row.fetch("prompt") } } }
  end

  # A negative example can legitimately select a different skill. These
  # regressions instead require a particular skill or explicit abstention.
  def self.exact_cases(catalog, cases = JSON.parse(File.read(File.join(ROOT, "tests/routing_regressions.json"))))
    raise ArgumentError, "Expected regression cases" unless cases.is_a?(Array) && !cases.empty?

    labels = {}
    cases.each do |row|
      unless row.is_a?(Hash) && row.keys.sort == %w[expected prompt] &&
             row["prompt"].is_a?(String) && !row["prompt"].strip.empty? &&
             (row["expected"].nil? || catalog.key?(row["expected"]))
        raise ArgumentError, "Each case needs a prompt and an expected skill name or null"
      end
      id = Digest::SHA256.hexdigest(row["prompt"])[0, 16]
      raise ArgumentError, "Duplicate regression prompt at #{id}" if labels.key?(id)

      labels[id] = row
    end
    labels.sort.to_h
  end

  def self.validate_predictions(catalog, labels, predictions)
    unless predictions.is_a?(Hash) && predictions.keys.sort == labels.keys.sort
      raise ArgumentError, "Expected one prediction for every exported id. Use null for no selection."
    end
    predictions.each do |id, choice|
      raise ArgumentError, "Unknown skill at #{id}" unless choice.nil? || catalog.key?(choice)
    end
  end

  def self.score_exact(catalog, labels, predictions)
    validate_predictions(catalog, labels, predictions)
    errors = []
    labels.each do |id, row|
      choice = predictions.fetch(id)
      errors << row.merge("id" => id, "selected" => choice) unless choice == row.fetch("expected")
    end
    { "exact" => labels.size - errors.size, "total" => labels.size, "failures" => errors }
  end

  def self.score(catalog, labels, predictions)
    validate_predictions(catalog, labels, predictions)
    errors = []
    hits = { "included" => 0, "excluded" => 0 }
    labels.each do |id, row|
      choice = predictions.fetch(id)
      if (choice == row.fetch("skill")) == row.fetch("positive")
        hits[row.fetch("positive") ? "included" : "excluded"] += 1
      else
        errors << row.merge("id" => id, "selected" => choice)
      end
    end
    hits.merge("per_group" => catalog.size, "failures" => errors)
  end
end

if $PROGRAM_NAME == __FILE__
  catalog, labels = Routes.suite
  exact = ARGV.delete("--exact")
  labels = Routes.exact_cases(catalog) if exact
  case ARGV
  when []
    puts "Validated #{labels.size} routing prompts across #{catalog.size} skills. No model ran."
  when ["--export"]
    puts JSON.pretty_generate(Routes.export(catalog, labels))
  else
    abort "Usage: ruby scripts/check_routes.rb [--exact] [--export | --score FILE]" unless ARGV.length == 2 && ARGV[0] == "--score"

    predictions = JSON.parse(File.read(ARGV[1]))
    report = exact ? Routes.score_exact(catalog, labels, predictions) : Routes.score(catalog, labels, predictions)
    puts JSON.pretty_generate(report)
    exit 1 unless report["failures"].empty?
  end
end
