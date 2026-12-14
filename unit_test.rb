# frozen_string_literal: true

require 'minitest/autorun'
require_relative 'sales_tax'

# Unit tests: one class per function under test.
class ParseLineTest < Minitest::Test
  def test_domestic_purchase
    assert_equal Purchase.new(
      quantity: 1,
      import_status: :domestic,
      description: 'music CD',
      shelf_price: 10_00
    ), parse_line('1 music CD at 10.00')
  end

  def test_price_with_nonzero_cents
    assert_equal 12_49, parse_line('2 book at 12.49').shelf_price
  end

  def test_imported_purchase
    assert_equal Purchase.new(
      quantity: 1,
      import_status: :imported,
      description: 'box of chocolates',
      shelf_price: 10_00
    ), parse_line('1 imported box of chocolates at 10.00')
  end
end

class ChargeTest < Minitest::Test
  def test_basic_tax_on_domestic_taxable_purchase
    assert_equal Charge.new(
      quantity: 1, import_status: :domestic, description: 'music CD', tax: 1_00, total: 11_00
    ), charge(one_music_cd_at(10_00))
  end

  def test_basic_tax_rounds_up_at_five_cent_boundaries
    assert_equal 5, charge(one_music_cd_at(49)).tax
    assert_equal 5, charge(one_music_cd_at(50)).tax
    assert_equal 10, charge(one_music_cd_at(51)).tax
  end

  def test_exempt_purchase_has_no_tax
    book = Purchase.new(quantity: 1, import_status: :domestic, description: 'book', shelf_price: 12_49)

    assert_equal Charge.new(
      quantity: 1, import_status: :domestic, description: 'book', tax: 0, total: 12_49
    ), charge(book)
  end

  def test_import_duty_on_exempt_purchase
    chocolates = Purchase.new(
      quantity: 1, import_status: :imported, description: 'box of chocolates', shelf_price: 10_00
    )

    assert_equal 50, charge(chocolates).tax
  end

  private

  # One domestic, taxable music CD at the given shelf price.
  def one_music_cd_at(shelf_price)
    Purchase.new(quantity: 1, import_status: :domestic, description: 'music CD', shelf_price: shelf_price)
  end
end

class ReceiptTest < Minitest::Test
  def test_one_charge
    charges = [
      Charge.new(quantity: 1, import_status: :domestic, description: 'music CD', tax: 1_00, total: 11_00)
    ]

    assert_equal <<~RECEIPT, receipt(charges)
      1 music CD: 11.00
      Sales Taxes: 1.00
      Total: 11.00
    RECEIPT
  end

  def test_imported_charge_prints_imported_marker
    charges = [
      Charge.new(quantity: 1, import_status: :imported, description: 'box of chocolates', tax: 50, total: 10_50)
    ]

    assert_equal <<~RECEIPT, receipt(charges)
      1 imported box of chocolates: 10.50
      Sales Taxes: 0.50
      Total: 10.50
    RECEIPT
  end
end
