# frozen_string_literal: true

require_relative "test_helper"

class ParserTest < Minitest::Test
  include HanacTestHelper

  def test_assignment
    assert_equal "(控える 甲 1)", parse("甲を一と控えます。").sexp
  end

  def test_print
    assert_equal "(申し上げる 甲)", parse("甲を申し上げます。").sexp
  end

  def test_if_with_else_if_and_else
    source = <<~WA
      もし 甲が零なら、
        「零」を申し上げます。
      そうでなけりゃ もし 甲が一なら、
        「一」を申し上げます。
      そうでなけりゃ、
        「他」を申し上げます。
      と、こういう寸法でございます。
    WA
    sexp = parse(source).sexp
    assert_includes sexp, "(eq 甲 0)"
    assert_includes sexp, "(eq 甲 1)"
    assert_includes sexp, "(そうでなけりゃ"
  end

  def test_for_count
    source = <<~WA
      甲を一から百まで、一つずつ番を進めまして、
        甲を申し上げます。
      と、順に運びます。
    WA
    assert_includes parse(source).sexp, "(数え運ぶ 甲 1 100"
  end

  def test_for_count_with_variable_step
    source = <<~WA
      甲を一から五まで、二つずつ番を進めまして、
        甲を申し上げます。
      と、順に運びます。
    WA
    assert_includes parse(source).sexp, "(数え運ぶ 甲 1 5 2"
  end

  def test_function_definition
    source = <<~WA
      『階乗』のご用と申しますのは、甲をお預かりして、
        答えは甲でございます。
      これにて『階乗』のご用はおしまいでございます。
    WA
    assert_includes parse(source).sexp, "(goyo 階乗 (params 甲)"
  end

  def test_grouped_expression_is_left_associative_with_groups
    assert_equal "(申し上げる (mul (add 7 3) 2))",
                 parse("【七と三の和】と二の積を申し上げます。").sexp
  end

  def test_logic_expression
    assert_equal "(申し上げる (or (and 本当 嘘) 本当))",
                 parse("本当で、なおかつ嘘か、または本当を申し上げます。").sexp
  end

  def test_boolean_expression_condition
    source = <<~WA
      もし 本当で、なおかつ嘘なら、
        「ない」を申し上げます。
      と、こういう寸法でございます。
    WA
    assert_includes parse(source).sexp, "(もし (and 本当 嘘)"
  end

  def test_speaker_speech
    assert_equal "(台詞 番頭 \"いらっしゃい\")",
                 parse("番頭が「いらっしゃい」を申し上げます。").sexp
  end

  def test_free_narration
    assert_equal "(口上 \"ここでしばらく帳場の様子を眺めます\")",
                 parse("ここでしばらく帳場の様子を眺めます。").sexp
  end
end
