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
      shelf_price: BigDecimal('10.00')
    ), parse_line('1 music CD at 10.00')
  end

  def test_price_with_nonzero_cents
    assert_equal BigDecimal('12.49'), parse_line('2 book at 12.49').shelf_price
  end

  def test_imported_purchase
    assert_equal Purchase.new(
      quantity: 1,
      import_status: :imported,
      description: 'box of chocolates',
      shelf_price: BigDecimal('10.00')
    ), parse_line('1 imported box of chocolates at 10.00')
  end

  def test_short_prices
    assert_equal BigDecimal('15.00'), parse_line('1 music CD at 15').shelf_price
    assert_equal BigDecimal('12.50'), parse_line('1 book at 12.5').shelf_price
    assert_equal BigDecimal('0.50'), parse_line('1 chocolate bar at .50').shelf_price
  end

  def test_import_marker_ignores_capitalization
    assert_equal Purchase.new(
      quantity: 1,
      import_status: :imported,
      description: 'Box of Chocolates',
      shelf_price: BigDecimal('10.00')
    ), parse_line('1 IMPORTED Box of Chocolates at 10.00')
  end

  def test_collapses_extra_spaces_and_tabs
    assert_equal Purchase.new(
      quantity: 1,
      import_status: :imported,
      description: 'box of chocolates',
      shelf_price: BigDecimal('10.00')
    ), parse_line(" 1  imported\tbox of  chocolates at   10.00 ")
  end

  def test_rejects_malformed_lines
    [
      '0 music CD at 14.99',   # quantity 0
      '-1 music CD at 14.99',  # negative quantity
      'one music CD at 14.99', # non-number quantity
      '1 music CD at -14.99',  # negative price
      '1 music CD at abc',     # non-number price
      '1 music CD at 1e2',     # scientific notation
      '1 music CD at 12.499',  # sub-cent price
      '1 music CD at 12.',     # decimal point without cents
      '1 music CD at .',       # decimal point alone
      '1 music CD at',         # no price
      '1 music CD 14.99',      # no "at"
      '1 at 14.99',            # missing product name
      '1 imported at 14.99',   # only the import marker
      '1 IMPORTED at 14.99'    # only the import marker, capitalized
    ].each { |line| assert_nil parse_line(line), line }
  end
end

class TaxPercentTest < Minitest::Test
  def test_domestic_exempt_purchase
    book = Purchase.new(
      quantity: 1, import_status: :domestic, description: 'book', shelf_price: BigDecimal('12.49')
    )

    assert_equal 0, tax_percent(book)
  end

  def test_exempt_name_ignores_capitalization
    book = Purchase.new(
      quantity: 1, import_status: :domestic, description: 'Book', shelf_price: BigDecimal('12.49')
    )

    assert_equal 0, tax_percent(book)
  end

  def test_domestic_taxable_purchase
    music_cd = Purchase.new(
      quantity: 1, import_status: :domestic, description: 'music CD', shelf_price: BigDecimal('14.99')
    )

    assert_equal 10, tax_percent(music_cd)
  end

  def test_imported_exempt_purchase
    chocolates = Purchase.new(
      quantity: 1, import_status: :imported, description: 'box of chocolates', shelf_price: BigDecimal('10.00')
    )

    assert_equal 5, tax_percent(chocolates)
  end

  def test_imported_taxable_purchase
    perfume = Purchase.new(
      quantity: 1, import_status: :imported, description: 'bottle of perfume', shelf_price: BigDecimal('47.50')
    )

    assert_equal 15, tax_percent(perfume)
  end

  def test_exempt_name_must_match_whole_description
    cover = Purchase.new(
      quantity: 1, import_status: :domestic, description: 'book cover', shelf_price: BigDecimal('5.00')
    )

    assert_equal 10, tax_percent(cover)
  end
end

class UnitTaxTest < Minitest::Test
  def test_rounds_up_at_five_cent_boundaries
    assert_equal BigDecimal('0.05'), unit_tax(BigDecimal('0.49'), 10)
    assert_equal BigDecimal('0.05'), unit_tax(BigDecimal('0.50'), 10)
    assert_equal BigDecimal('0.10'), unit_tax(BigDecimal('0.51'), 10)
  end

  def test_rounds_up_import_duty
    assert_equal BigDecimal('0.60'), unit_tax(BigDecimal('11.25'), 5)
  end

  def test_rounds_up_combined_rate
    assert_equal BigDecimal('7.15'), unit_tax(BigDecimal('47.50'), 15)
  end
end

class ChargeTest < Minitest::Test
  def test_basic_tax_on_domestic_taxable_purchase
    music_cd = Purchase.new(
      quantity: 1, import_status: :domestic, description: 'music CD', shelf_price: BigDecimal('10.00')
    )

    assert_equal Charge.new(
      quantity: 1, import_status: :domestic, description: 'music CD',
      tax: BigDecimal('1.00'), total: BigDecimal('11.00')
    ), charge(music_cd)
  end

  def test_adds_rates_before_rounding
    pen = Purchase.new(
      quantity: 1, import_status: :imported, description: 'pen', shelf_price: BigDecimal('0.30')
    )

    assert_equal BigDecimal('0.05'), charge(pen).tax
  end
end

class FormatMoneyTest < Minitest::Test
  def test_keeps_cents_on_large_amounts
    assert_equal '100000000000000000.01', format_money(BigDecimal('100000000000000000.01'))
  end
end

class ReceiptTest < Minitest::Test
  def test_one_charge
    charges = [
      Charge.new(
        quantity: 1, import_status: :domestic, description: 'music CD',
        tax: BigDecimal('1.00'), total: BigDecimal('11.00')
      )
    ]

    assert_equal <<~RECEIPT, receipt(charges)
      1 music CD: 11.00
      Sales Taxes: 1.00
      Total: 11.00
    RECEIPT
  end

  def test_imported_charge_prints_imported_marker
    charges = [
      Charge.new(
        quantity: 1, import_status: :imported, description: 'box of chocolates',
        tax: BigDecimal('0.50'), total: BigDecimal('10.50')
      )
    ]

    assert_equal <<~RECEIPT, receipt(charges)
      1 imported box of chocolates: 10.50
      Sales Taxes: 0.50
      Total: 10.50
    RECEIPT
  end
end

class InvalidLinesMessageTest < Minitest::Test
  def test_one_invalid_line
    assert_equal <<~MESSAGE.chomp, invalid_lines_message({ 3 => 'foo' })
      Error: 1 invalid line
      Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
      Line 3: foo
    MESSAGE
  end
end
