require 'spec_helper'

RSpec.describe BrazilianUtils::CID10Utils do
  describe '.is_valid' do
    it 'accepts a category or a subcategory, dotted or not' do
      expect(described_class.is_valid('F32')).to be true
      expect(described_class.is_valid('F32.2')).to be true
      expect(described_class.valid?('f322')).to be true
    end

    it 'rejects a code out of the table' do
      expect(described_class.is_valid('F32.7')).to be false
      expect(described_class.is_valid('ZZZ')).to be false
      expect(described_class.is_valid(nil)).to be false
    end
  end

  describe '.get' do
    it 'returns the code without the dot and the description' do
      expect(described_class.get('F32.2')).to eq(
        code: 'F322', description: 'Episódio depressivo grave sem sintomas psicóticos'
      )
      expect(described_class.get('F32')).to eq(code: 'F32', description: 'Episódios depressivos')
    end

    it 'returns nil for an unknown code' do
      expect(described_class.get('ZZZ')).to be_nil
    end
  end

  describe '.format and .parse' do
    it 'adds and removes the dot' do
      expect(described_class.format('f322')).to eq('F32.2')
      expect(described_class.parse('F32.2')).to eq('F322')
    end
  end
end
