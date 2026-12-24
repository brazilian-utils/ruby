require 'spec_helper'

RSpec.describe BrazilianUtils::CSTIBSCBSUtils do
  it 'looks up a code of the table' do
    expect(described_class.is_valid('000')).to be true
    expect(described_class.get('000')).to eq(code: '000', description: 'Tributação integral')
  end

  it 'rejects a code out of the table' do
    expect(described_class.valid?('999')).to be false
    expect(described_class.get('999')).to be_nil
    expect(described_class.is_valid(nil)).to be false
  end
end
