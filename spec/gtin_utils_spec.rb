require 'spec_helper'

RSpec.describe BrazilianUtils::GTINUtils do
  describe '.is_valid' do
    it 'validates the check digit' do
      expect(described_class.is_valid('7891000315507')).to be true
      expect(described_class.valid?('7891000315508')).to be false
      expect(described_class.is_valid(nil)).to be false
    end

    it 'restricts the lengths' do
      expect(described_class.is_valid('7891000315507', lengths: [13])).to be true
      expect(described_class.is_valid('7891000315507', lengths: [14])).to be false
    end
  end

  describe '.get_info' do
    it 'reads the type and the prefix' do
      expect(described_class.get_info('7891000315507')).to include(
        type: 'GTIN-13', length: 13, prefix: '789', isBrazilian: true, checkDigit: 7
      )
      expect(described_class.get_info('7891000315508')).to be_nil
    end
  end

  it 'ignores options that are not a Hash' do
    expect(described_class.is_valid('7891000315507', nil)).to eq(true)
  end
end
