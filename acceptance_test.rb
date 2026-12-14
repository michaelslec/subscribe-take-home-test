# frozen_string_literal: true

require 'minitest/autorun'
require 'open3'

# Acceptance tests: one class per kind of purchase, one test per scenario.
# Each test runs the real program: basket text in, receipt out.

# Run sales_tax.rb with a basket on standard input.
module Checkout
  # Assert that the program succeeds and prints the expected receipt.
  def assert_checkout(basket, expected_receipt)
    receipt, error, status = Open3.capture3(
      RbConfig.ruby, 'sales_tax.rb', stdin_data: basket, chdir: __dir__
    )

    assert status.success?, error
    assert_equal expected_receipt, receipt
  end

  # Assert that the program rejects the basket: it prints the expected
  # error on stderr, prints no receipt, and exits with status 1.
  def assert_rejected(basket, expected_error)
    receipt, error, status = Open3.capture3(
      RbConfig.ruby, 'sales_tax.rb', stdin_data: basket, chdir: __dir__
    )

    assert_equal expected_error, error
    assert_equal '', receipt
    assert_equal 1, status.exitstatus
  end
end

class DomesticPurchaseTest < Minitest::Test
  include Checkout

  def test_taxable_item
    assert_checkout "1 music CD at 10.00\n", <<~RECEIPT
      1 music CD: 11.00
      Sales Taxes: 1.00
      Total: 11.00
    RECEIPT
  end

  def test_tax_rounds_up
    assert_checkout "1 music CD at 14.99\n", <<~RECEIPT
      1 music CD: 16.49
      Sales Taxes: 1.50
      Total: 16.49
    RECEIPT
  end

  def test_exempt_item
    assert_checkout "1 book at 12.49\n", <<~RECEIPT
      1 book: 12.49
      Sales Taxes: 0.00
      Total: 12.49
    RECEIPT
  end
end

class ImportedPurchaseTest < Minitest::Test
  include Checkout

  def test_exempt_item
    assert_checkout "1 imported box of chocolates at 10.00\n", <<~RECEIPT
      1 imported box of chocolates: 10.50
      Sales Taxes: 0.50
      Total: 10.50
    RECEIPT
  end

  def test_taxable_item
    assert_checkout "1 imported bottle of perfume at 47.50\n", <<~RECEIPT
      1 imported bottle of perfume: 54.65
      Sales Taxes: 7.15
      Total: 54.65
    RECEIPT
  end

  def test_several_units
    assert_checkout "3 imported boxes of chocolates at 11.25\n", <<~RECEIPT
      3 imported boxes of chocolates: 35.55
      Sales Taxes: 1.80
      Total: 35.55
    RECEIPT
  end
end

class SampleBasketTest < Minitest::Test
  include Checkout

  def test_basket_1
    assert_checkout <<~BASKET, <<~RECEIPT
      2 book at 12.49
      1 music CD at 14.99
      1 chocolate bar at 0.85
    BASKET
      2 book: 24.98
      1 music CD: 16.49
      1 chocolate bar: 0.85
      Sales Taxes: 1.50
      Total: 42.32
    RECEIPT
  end

  def test_basket_2
    assert_checkout <<~BASKET, <<~RECEIPT
      1 imported box of chocolates at 10.00
      1 imported bottle of perfume at 47.50
    BASKET
      1 imported box of chocolates: 10.50
      1 imported bottle of perfume: 54.65
      Sales Taxes: 7.65
      Total: 65.15
    RECEIPT
  end

  def test_basket_3
    assert_checkout <<~BASKET, <<~RECEIPT
      1 imported bottle of perfume at 27.99
      1 bottle of perfume at 18.99
      1 packet of headache pills at 9.75
      3 imported boxes of chocolates at 11.25
    BASKET
      1 imported bottle of perfume: 32.19
      1 bottle of perfume: 20.89
      1 packet of headache pills: 9.75
      3 imported boxes of chocolates: 35.55
      Sales Taxes: 7.90
      Total: 98.38
    RECEIPT
  end
end

class BasketInputTest < Minitest::Test
  include Checkout

  def test_reports_every_bad_line_and_prints_no_receipt
    assert_rejected <<~BASKET, <<~ERROR
      1 book at 12.49
      0 music CD at 14.99
      1 chocolate bar at 0.85
      1 imported bottle of perfume
    BASKET
      Error: 2 invalid lines
      Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
      Line 2: 0 music CD at 14.99
      Line 4: 1 imported bottle of perfume
    ERROR
  end

  def test_skips_blank_lines
    assert_checkout "\n2 book at 12.49\n   \n1 music CD at 14.99\n\t\n1 chocolate bar at 0.85", <<~RECEIPT
      2 book: 24.98
      1 music CD: 16.49
      1 chocolate bar: 0.85
      Sales Taxes: 1.50
      Total: 42.32
    RECEIPT
  end

  def test_counts_blank_lines_in_line_numbers
    assert_rejected "\n1 book at 12.49\n   \n0 music CD at 14.99", <<~ERROR
      Error: 1 invalid line
      Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
      Line 4: 0 music CD at 14.99
    ERROR
  end

  def test_empty_basket
    assert_checkout '', <<~RECEIPT
      Sales Taxes: 0.00
      Total: 0.00
    RECEIPT
  end

  def test_collapses_extra_spaces_and_tabs
    assert_checkout "  1   music\tCD  at   14.99  \n1 imported  box of\tchocolates at 10.00\n", <<~RECEIPT
      1 music CD: 16.49
      1 imported box of chocolates: 10.50
      Sales Taxes: 2.00
      Total: 26.99
    RECEIPT
  end

  def test_ignores_capitalization_when_matching
    assert_checkout "1 Book at 12.49\n1 IMPORTED Box of Chocolates at 10.00\n", <<~RECEIPT
      1 Book: 12.49
      1 imported Box of Chocolates: 10.50
      Sales Taxes: 0.50
      Total: 22.99
    RECEIPT
  end

  def test_imported_inside_the_product_name_does_not_add_duty
    assert_checkout "1 case for imported CDs at 10.00\n", <<~RECEIPT
      1 case for imported CDs: 11.00
      Sales Taxes: 1.00
      Total: 11.00
    RECEIPT
  end

  def test_requires_lowercase_at
    assert_rejected "1 book AT 12.49\n", <<~ERROR
      Error: 1 invalid line
      Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
      Line 1: 1 book AT 12.49
    ERROR
  end

  def test_accepts_short_prices
    assert_checkout "1 music CD at 15\n1 book at 12.5\n1 chocolate bar at .50\n", <<~RECEIPT
      1 music CD: 16.50
      1 book: 12.50
      1 chocolate bar: 0.50
      Sales Taxes: 1.50
      Total: 29.50
    RECEIPT
  end

  def test_prices_with_leading_zeros_are_decimal
    assert_checkout "1 book at 010.00\n1 chocolate bar at 1.08\n", <<~RECEIPT
      1 book: 10.00
      1 chocolate bar: 1.08
      Sales Taxes: 0.00
      Total: 11.08
    RECEIPT
  end

  def test_large_amounts_keep_exact_cents
    assert_checkout "1000000 imported bottle of perfume at 100000000000000000.01\n", <<~RECEIPT
      1000000 imported bottle of perfume: 115000000000000000060000.00
      Sales Taxes: 15000000000000000050000.00
      Total: 115000000000000000060000.00
    RECEIPT
  end
end
