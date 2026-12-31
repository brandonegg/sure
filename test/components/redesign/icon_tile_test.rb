require "test_helper"

class Redesign::IconTileTest < ActiveSupport::TestCase
  test "a category colour maps to the nearest of the fixed tones" do
    { "#e99537" => "orange", "#4da568" => "green", "#6471eb" => "indigo", "#db5a54" => "orange", "#df4e92" => "pink",
      "#61c9ea" => "blue", "#805dee" => "violet", "#737373" => "slate" }.each do |hex, tone|
      assert_equal tone, Redesign::IconTile.tone_for(hex), hex
    end
  end

  test "anything that is not a hex colour is slate" do
    [ nil, "", "red", "var(--x)", "#fff" ].each { |value| assert_equal "slate", Redesign::IconTile.tone_for(value) }
  end
end
