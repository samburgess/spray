class Circuit < Route
  GRADES = (%w[5.8 5.9] + (10..15).flat_map { |number| ("a".."d").map { |letter| "5.#{number}#{letter}" } }).freeze
end
