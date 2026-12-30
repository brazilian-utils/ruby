require 'spec_helper'

RSpec.describe BrazilianUtils::CESTUtils do
  describe '.is_valid' do
    it 'accepts a code of the table, masked or not' do
      expect(described_class.is_valid('0100100')).to be true
      expect(described_class.is_valid('01.001.00')).to be true
      expect(described_class.valid?('01.001.00')).to be true
    end

    it 'rejects a code out of the table' do
      expect(described_class.is_valid('9999999')).to be false
      expect(described_class.is_valid(nil)).to be false
    end
  end

  describe '.get' do
    it 'returns the code, the description and the segment' do
      expect(described_class.get('01.001.00')).to include(code: '0100100', segment: 'Autopeças')
    end

    it 'returns nil for an unknown code' do
      expect(described_class.get('9999999')).to be_nil
    end
  end

  describe '.format and .parse' do
    it 'masks and unmasks' do
      expect(described_class.format('0100100')).to eq('01.001.00')
      expect(described_class.format('100100', pad: true)).to eq('01.001.00')
      expect(described_class.parse('01.001.00')).to eq('0100100')
    end
  end

  it 'reads options with String keys and ignores what is not a Hash' do
    expect(described_class.format('0100100', nil)).to eq('01.001.00')
    expect(described_class.format('100100', 'pad' => true)).to eq('01.001.00')
  end
end
