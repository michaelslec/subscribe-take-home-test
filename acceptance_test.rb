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
