require 'spec_helper'

RSpec.describe BrazilianUtils::ClassTribUtils do
  it 'looks up a code of the table' do
    expect(described_class.is_valid('200001')).to be true
    expect(described_class.get('200001')).to include(code: '200001', cst: '200')
  end

  it 'checks the code against a CST' do
    expect(described_class.is_valid('200001', cst: '200')).to be true
    expect(described_class.is_valid('200001', cst: '000')).to be false
  end

  it 'rejects a code out of the table' do
    expect(described_class.valid?('999999')).to be false
    expect(described_class.get('999999')).to be_nil
  end

  it 'has the classifications of the table published on 2026-12-23' do
    expect(described_class.get('620007')).to include(
      cst: '620', name: 'Perecimento, deterioração, roubo, furto ou extravio no regime monofásico'
    )
    expect(described_class.get('220001')).to be_nil
  end
end
