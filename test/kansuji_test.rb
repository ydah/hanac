# frozen_string_literal: true

require_relative "test_helper"

class KansujiTest < Minitest::Test
  def test_zero_forms
    assert_equal 0, Hanac::Kansuji.parse("〇")
    assert_equal 0, Hanac::Kansuji.parse("零")
  end

  def test_basic_numbers
    assert_equal 1, Hanac::Kansuji.parse("一")
    assert_equal 10, Hanac::Kansuji.parse("十")
    assert_equal 15, Hanac::Kansuji.parse("十五")
    assert_equal 100, Hanac::Kansuji.parse("百")
    assert_equal 321, Hanac::Kansuji.parse("三百二十一")
    assert_equal 1234, Hanac::Kansuji.parse("千二百三十四")
  end
end
