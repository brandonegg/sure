require "test_helper"

class Redesign::LineChartTest < ActiveSupport::TestCase
  test "scales points to the box, highest value at the top" do
    chart = Redesign::LineChart.new(points: [ [ 0, "a" ], [ 50, "b" ], [ 100, "c" ] ], label: "Chart")

    assert_equal [ [ 0.0, 200.0 ], [ 300.0, 100.0 ], [ 600.0, 0.0 ] ], chart.coordinates
    assert_equal [ [ 100.0, "a" ], [ 50.0, "b" ], [ 0.0, "c" ] ], chart.scrub_points
  end

  test "a flat series is drawn in the middle" do
    chart = Redesign::LineChart.new(points: [ [ 5, "a" ], [ 5, "b" ] ], label: "Chart")

    assert_equal [ 100.0, 100.0 ], chart.coordinates.map(&:last)
  end

  test "the curve never leaves the range of its values" do
    chart = Redesign::LineChart.new(points: [ 0, 0, 90, 100, 100, 10 ].map { |value| [ value, "" ] }, label: "Chart")

    ys = chart.line_path.scan(/-?[\d.]+/).map(&:to_f).each_slice(2).map(&:last)
    assert ys.all? { |y| y.between?(0, 200) }, ys.inspect
  end

  test "one point is not a line" do
    assert_not Redesign::LineChart.new(points: [ [ 1, "a" ] ], label: "Chart").render?
  end
end
