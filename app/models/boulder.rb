class Boulder < Route
  GRADES = (0..18).map { |number| "V#{number}" }.freeze
end
