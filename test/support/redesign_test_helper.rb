# The test environment defaults to the classic design, so existing tests keep
# covering it. Tests of the redesign opt a user in.
module RedesignTestHelper
  def use_redesign(user)
    user.update!(preferences: (user.preferences || {}).merge("design" => "redesign"))
  end
end
