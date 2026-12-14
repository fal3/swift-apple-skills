# frozen_string_literal: true

# Check for explicit instructions. A bare "Do not use for ..." must not
# double as a positive trigger. Prompt tests cover the meaning separately.
module DescriptionBoundaries
  def self.inclusion?(description)
    description.match?(/(?:\A|[.!?]\s+)use (?:only )?(?:when|for|to)\s+\S/i)
  end

  def self.exclusion?(description)
    description.match?(/(?:\A|[.!?]\s+)(?:skip|exclude)\s+\w/i) ||
      description.match?(/\bdo not (?:use|activate|enable|invent)\b|not for|use .+ instead|instead,? use|avoid (?:using|activating)/i)
  end
end
