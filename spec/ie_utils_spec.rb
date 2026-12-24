require 'spec_helper'

RSpec.describe BrazilianUtils::IEUtils do
  describe '.is_valid' do
    it 'accepts a 12-digit SP registration' do
      expect(described_class.is_valid('110042490114', 'SP')).to be true
    end

    it 'accepts an 8-digit RJ registration' do
      expect(described_class.is_valid('12345674', 'RJ')).to be true
    end

    it 'accepts an SP produtor rural registration (P + 12 digits)' do
      expect(described_class.is_valid('P011004243002', 'SP')).to be true
    end

    it 'accepts an 11-digit MT registration' do
      expect(described_class.is_valid('12345678900', 'MT')).to be true
    end

    it 'accepts one of BA\'s two valid lengths (9 digits)' do
      expect(described_class.is_valid('123456748', 'BA')).to be true
    end

    it 'is case-insensitive on the UF' do
      expect(described_class.is_valid('12345674', 'rj')).to be true
    end

    it 'accepts a masked value' do
      expect(described_class.is_valid('110.042.490.114', 'SP')).to be true
    end

    it 'rejects the wrong length for the state' do
      expect(described_class.is_valid('123456789', 'SP')).to be false
    end

    it 'rejects an unknown UF' do
      expect(described_class.is_valid('123456789', 'XX')).to be false
    end

    it 'rejects empty input' do
      expect(described_class.is_valid('', 'SP')).to be false
    end

    it 'rejects a wrong check digit' do
      expect(described_class.is_valid('12345678', 'RJ')).to be false
      expect(described_class.is_valid('110.042.490.115', 'SP')).to be false
    end
  end

  describe '.valid?' do
    it 'is an alias for is_valid' do
      expect(described_class.valid?('12345674', 'RJ')).to be true
    end
  end

  describe 'the Hash form' do
    it 'checks the digits of the state' do
      expect(described_class.is_valid(value: '110.042.490.114', stateCode: 'SP')).to be true
      expect(described_class.is_valid(value: '110.042.490.115', stateCode: 'SP')).to be false
      expect(described_class.is_valid('value' => '0108368143106', 'stateCode' => 'AC')).to be true
      expect(described_class.is_valid('value' => '0187634580933', 'stateCode' => 'AC')).to be false
    end

    it 'is false without a state' do
      expect(described_class.is_valid(value: '110.042.490.114')).to be false
      expect(described_class.is_valid(value: '110.042.490.114', stateCode: 'XX')).to be false
    end
  end

  describe 'the positional form' do
    it 'gives the same answer as the Hash one' do
      ['110.042.490.114', '110.042.490.115', 'P011004243002', '123', '', nil, 110_042_490_114].each do |value|
        expect(described_class.is_valid(value, 'SP')).to eq(described_class.is_valid(value: value, stateCode: 'SP'))
      end
    end
  end
end
