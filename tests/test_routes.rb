# frozen_string_literal: true

require_relative "../scripts/check_routes"
require_relative "../scripts/description_boundaries"

{
  "Use only for transcription. Skip recording alone." => [true, true],
  "Use when building forms. Exclude architecture reviews." => [true, true],
  "Build interfaces. Use for layouts. Do not use for audio." => [true, true],
  "Do not use for older speech engines." => [false, true],
  "Skip file processing." => [false, true],
  "Use to build a skip button." => [true, false],
  "Use for playback. Skip." => [true, false],
  "A useful editor." => [false, false]
}.each do |description, expected|
  flags = [DescriptionBoundaries.inclusion?(description), DescriptionBoundaries.exclusion?(description)]
  raise "Incorrect trigger boundaries for #{description}" unless flags == expected
end

catalog, labels = Routes.suite
raise "Export leaked labels" unless Routes.export(catalog, labels)["cases"].all? { |row| row.keys.sort == %w[id prompt] }

selections = labels.transform_values { |row| row["positive"] ? row["skill"] : nil }
raise "Perfect predictions rejected" unless Routes.score(catalog, labels, selections)["failures"].empty?

abstentions = selections.transform_values { nil }
raise "Missing positive errors" unless Routes.score(catalog, labels, abstentions)["failures"].size == catalog.size

all_selected = labels.transform_values { |row| row["skill"] }
raise "Missing negative errors" unless Routes.score(catalog, labels, all_selected)["failures"].size == catalog.size

[{}, selections.merge("extra" => nil), selections.merge(labels.keys.first => "unknown")].each do |bad|
  begin
    Routes.score(catalog, labels, bad)
    raise "Accepted an invalid prediction set"
  rescue ArgumentError
    # Expected.
  end
end
exact = Routes.exact_cases(catalog)
raise "Exact export leaked answers" unless Routes.export(catalog, exact)["cases"].all? { |row| row.keys.sort == %w[id prompt] }
answers = exact.transform_values { |row| row.fetch("expected") }
raise "Correct exact decisions rejected" unless Routes.score_exact(catalog, exact, answers)["exact"] == exact.size

skip = answers.key(nil)
raise "Missing abstention case" unless skip
wrong = answers.merge(skip => catalog.keys.first)
failures = Routes.score_exact(catalog, exact, wrong)["failures"]
raise "Wrong alternative counted as abstention" unless failures.size == 1 && failures.first["id"] == skip
raise "All-null predictions accepted" if Routes.score_exact(catalog, exact, answers.transform_values { nil })["failures"].empty?

sample = exact.values.first
[[], [sample, sample], [{ "prompt" => "missing label" }], [sample.merge("expected" => "missing-skill")]].each do |bad|
  begin
    Routes.exact_cases(catalog, bad)
    raise "Accepted malformed regression cases"
  rescue ArgumentError
    # Expected.
  end
end
puts "Routing scorer checks passed."
