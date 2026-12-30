require 'spec_helper'

RSpec.describe BrazilianUtils::ServiceItemUtils do
  it 'looks up a subitem of the LC 116/2003 list' do
    expect(described_class.is_valid('1.02')).to be true
    expect(described_class.valid?('0102')).to be true
    expect(described_class.get('0102')).to eq(code: '1.02', description: 'Programação.')
  end

  it 'rejects a subitem out of the list' do
    expect(described_class.is_valid('99.99')).to be false
    expect(described_class.get('99.99')).to be_nil
    expect(described_class.is_valid(nil)).to be false
  end
end
