require 'spec_helper'

RSpec.describe BrazilianUtils::SUFRAMAUtils do
  it 'validates the check digit, masked or not' do
    expect(described_class.is_valid('101234015')).to be true
    expect(described_class.valid?('10.1234.015')).to be true
    expect(described_class.is_valid('101234016')).to be false
    expect(described_class.is_valid(nil)).to be false
  end

  it 'masks and unmasks' do
    expect(described_class.format('101234015')).to eq('10.1234.015')
    expect(described_class.parse('10.1234.015')).to eq('101234015')
  end

  it 'generates valid numbers' do
    50.times { expect(described_class.is_valid(described_class.generate)).to be true }
  end
end
