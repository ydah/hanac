# frozen_string_literal: true

require_relative "test_helper"

class InterpreterTest < Minitest::Test
  include HanacTestHelper

  def test_print_string
    assert_equal "○\n", run_source("「○」を申し上げます。")
  end

  def test_arithmetic
    assert_equal "20\n", run_source("【七と三の和】と二の積を申し上げます。")
    assert_equal "8\n", run_source("【七と三の差】と二の積を申し上げます。")
  end

  def test_logic_expressions
    assert_equal "嘘\n", run_source("本当で、なおかつ嘘を申し上げます。")
    assert_equal "本当\n", run_source("嘘か、または本当を申し上げます。")
  end

  def test_logic_condition
    source = <<~WA
      乙を本当と控えます。
      もし 本当で、なおかつ乙なら、
        「通る」を申し上げます。
      そうでなけりゃ、
        「通らない」を申し上げます。
      と、こういう寸法でございます。
    WA
    assert_equal "通る\n", run_source(source)
  end

  def test_for_count_variable_step
    source = <<~WA
      甲を一から五まで、二つずつ番を進めまして、
        甲を申し上げます。
      と、順に運びます。
    WA
    assert_equal "1\n3\n5\n", run_source(source)
  end

  def test_speaker_speech
    assert_equal "番頭「いらっしゃい」\n", run_source("番頭が「いらっしゃい」を申し上げます。")
  end

  def test_free_narration_is_ignored_at_runtime
    source = <<~WA
      ここでしばらく帳場の様子を眺めます。
      「働く文だけが出ます」を申し上げます。
      さてさて、勘定はまだ続きます。
    WA
    assert_equal "働く文だけが出ます\n", run_source(source)
  end

  def test_chobazuke_example
    assert_equal "へえ、お勘定でございます\n85\n", run_source(example("chobazuke"))
  end

  def test_hizubazu_example
    expected = (1..100).map do |n|
      if (n % 15).zero?
        "ひずばず"
      elsif (n % 5).zero?
        "ばず"
      elsif (n % 3).zero?
        "ひず"
      else
        n.to_s
      end
    end.join("\n") + "\n"
    assert_equal expected, run_source(example("hizubazu"))
  end

  def test_kaijou_example
    assert_equal "120\n", run_source(example("kaijou"))
  end

  def test_tashizan_example
    assert_equal "40\n10\n", run_source(example("tashizan"))
  end

  def test_aisatsu_example
    assert_equal "てやんでえ、今日はべらぼうにいい天気じゃねえか\n", run_source(example("aisatsu"))
  end

  def test_errors_have_edomae_messages
    assert_raises(Hanac::LexError) { Hanac.lex("@") }

    zero = assert_raises(Hanac::RuntimeError) { run_source("一と〇の商を申し上げます。") }
    assert_includes zero.message, "零で割る"

    missing_name = assert_raises(Hanac::RuntimeError) { run_source("甲を申し上げます。") }
    assert_includes missing_name.message, "帳面に控え"

    missing_function = assert_raises(Hanac::RuntimeError) { run_source("『無い用』に用を頼みます。") }
    assert_includes missing_function.message, "ご用帳"

    arity = assert_raises(Hanac::RuntimeError) do
      run_source(<<~WA)
        『足し算』のご用と申しますのは、甲と乙をお預かりして、
          答えは甲と乙の和でございます。
        これにて『足し算』のご用はおしまいでございます。
        『足し算』に一で用を頼みます。
      WA
    end
    assert_includes arity.message, "預かった品の数"
  end

  def test_lists_and_input_extension
    source = <<~WA
      品を空の並びに拵えます。
      品に一を加えます。
      品に二を加えます。
      品の数を申し上げます。
      品の二番目を申し上げます。
      尋ねた答えを返事と控えます。
      返事を申し上げます。
    WA
    assert_equal "2\n2\n42\n", run_source(source, input: "四十二\n")
  end
end
