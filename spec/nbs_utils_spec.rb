require 'spec_helper'

RSpec.describe BrazilianUtils::NBSUtils do
  describe '.is_valid' do
    it 'accepts a code of the table, masked or not' do
      expect(described_class.is_valid('101011100')).to be true
      expect(described_class.valid?('1.0101.11.00')).to be true
    end

    it 'rejects a code out of the table' do
      expect(described_class.is_valid('999999999')).to be false
      expect(described_class.is_valid(nil)).to be false
    end
  end

  describe '.get' do
    it 'returns the code and the description' do
      expect(described_class.get('1.0101.11.00')).to eq(
        code: '101011100',
        description: 'Serviços de construção de edificações residenciais de um e dois pavimentos'
      )
    end
  end

  describe '.format and .parse' do
    it 'masks and unmasks' do
      expect(described_class.format('101011100')).to eq('1.0101.11.00')
      expect(described_class.parse('1.0101.11.00')).to eq('101011100')
    end
  end

  it 'reads options with String keys and ignores what is not a Hash' do
    expect(described_class.format('101011100', nil)).to eq('1.0101.11.00')
    expect(described_class.format('01011100', 'pad' => true)).to eq('0.0101.11.00')
  end
end
