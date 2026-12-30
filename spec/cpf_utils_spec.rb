require 'spec_helper'

RSpec.describe BrazilianUtils::CPFUtils do
  describe 'the options of format_cpf' do
    it 'mask as far as the value goes' do
      expect(described_class.format_cpf('12345', pad: false)).to eq('123.45')
    end

    it 'pad with zeros' do
      expect(described_class.format_cpf('940377', pad: true)).to eq('000.009.403-77')
      expect(described_class.format_cpf('940377', 'pad' => true)).to eq('000.009.403-77')
    end

    it 'obfuscate' do
      expect(described_class.format_cpf('82178537464', obfuscate: true)).to eq('***.785.374-**')
    end
  end

  describe '.generate with a state' do
    it 'uses the fiscal region of the state' do
      20.times do
        cpf = described_class.generate('SP')
        expect(cpf[8]).to eq('8')
        expect(described_class.is_valid(cpf)).to be true
      end
    end
  end

  describe '.get_info' do
    it 'tells the fiscal region and its states' do
      expect(described_class.get_info('123.456.789-09')).to eq(
        base: '12345678', fiscalRegion: '9', states: %w[PR SC], checkDigits: '09'
      )
    end

    it 'returns nil for an invalid CPF' do
      expect(described_class.get_info('123.456.789-00')).to be_nil
    end
  end

  describe 'values that are not a CPF' do
    it 'format to an empty string with options, and have no info' do
      [nil, 1.5, -1, '', 'abc'].each { |value| expect(described_class.format_cpf(value, pad: true)).to eq('') }
      expect(described_class.get_info(12_345_678_909)).to be_nil
    end
  end
end
