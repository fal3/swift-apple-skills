# frozen_string_literal: true

require_relative "../scripts/check_routes"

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
puts "Routing scorer checks passed."
