# frozen_string_literal: true

require_relative "test_helper"

class LexerTest < Minitest::Test
  include HanacTestHelper

  def test_assignment_tokens
    assert_equal [
      [:name, "甲"],
      [:particle, "を"],
      [:num, 1],
      [:kw, "と控えます"],
      [:dot, "。"]
    ], lex_pairs("甲を一と控えます。")
  end

  def test_string_print_tokens
    assert_equal [
      [:str, "てやんでえ"],
      [:kw, "を申し上げます"],
      [:dot, "。"]
    ], lex_pairs("「てやんでえ」を申し上げます。")
  end

  def test_function_call_expression_tokens
    assert_equal [
      [:fname, "足し算"],
      [:particle, "に"],
      [:num, 7],
      [:particle, "と"],
      [:num, 3],
      [:kw, "で用を頼んだ答え"]
    ], lex_pairs("『足し算』に七と三で用を頼んだ答え")
  end

  def test_interjections_are_dropped
    assert_equal [
      [:name, "甲"],
      [:kw, "を申し上げます"],
      [:dot, "。"]
    ], lex_pairs("するってぇと、へえ、甲を申し上げます。")
  end

  def test_long_keywords_are_not_split
    assert_equal [
      [:kw, "と、こういう寸法でございます"],
      [:kw, "と、順に運びます"]
    ], lex_pairs("と、こういう寸法でございます と、順に運びます")
  end

  def test_logic_tokens
    assert_equal [
      [:name, "甲"],
      [:particle, "で"],
      [:kw, "なおかつ"],
      [:name, "乙"],
      [:particle, "か"],
      [:kw, "または"],
      [:name, "丙"]
    ], lex_pairs("甲で、なおかつ乙か、または丙")
  end

  def test_variable_step_tokens
    assert_equal [
      [:name, "甲"],
      [:particle, "を"],
      [:num, 1],
      [:kw, "から"],
      [:num, 5],
      [:kw, "まで"],
      [:num, 2],
      [:kw, "つずつ番を進めまして"]
    ], lex_pairs("甲を一から五まで、二つずつ番を進めまして、")
  end

  def test_free_narration_becomes_a_token
    assert_equal [
      [:narration, "今日はよい天気でございます"]
    ], lex_pairs("今日はよい天気でございます。")
  end

end
