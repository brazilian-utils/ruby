require 'spec_helper'
require_relative '../../scripts/data/isbn_ranges'

RSpec.describe Datasets::ISBNRanges do
  def rule(range, length)
    "<Rule><Range>#{range}</Range><Length>#{length}</Length></Rule>"
  end

  def message(rules)
    "<EAN.UCC><Prefix>978</Prefix><Agency>ISBN</Agency><Rules>#{rule('0000000-9999999', 1)}</Rules></EAN.UCC>" \
      "<Group><Prefix>978-65</Prefix><Agency>Brazil &amp; x</Agency><Rules>#{rules}</Rules></Group>"
  end

  it 'reads the ranges and fills the gaps with length 0' do
    table = described_class.parse(message(rule('0100000-0199999', 2) + rule('0200000-0999999', 3)))

    expect(table).to eq(
      'prefixes' => { '978' => [[9_999_999, 1]] },
      'groups' => { '978-65' => { 'agency' => 'Brazil & x', 'ranges' => [[99_999, 0], [199_999, 2], [999_999, 3], [9_999_999, 0]] } }
    )
    expect(JSON.parse(described_class.render(table))).to eq(table)
  end

  it 'rejects overlapping or malformed ranges' do
    expect { described_class.parse(message(rule('0000000-0199999', 2) + rule('0100000-0999999', 3))) }.to raise_error(/overlap/)
    expect { described_class.parse(message(rule('1-2', 2))) }.to raise_error(/978-65 has an unexpected range/)
  end
end
