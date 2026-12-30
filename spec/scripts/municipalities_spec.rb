require 'spec_helper'
require_relative '../../scripts/data/municipalities'

RSpec.describe Datasets::Municipalities do
  let(:older) { { 'id' => 3_550_308, 'nome' => 'São Paulo', 'microrregiao' => { 'mesorregiao' => { 'UF' => { 'sigla' => 'SP' } } } } }
  let(:newer) do
    { 'id' => 5_101_837, 'nome' => 'Boa Esperança do Norte', 'microrregiao' => nil,
      'regiao-imediata' => { 'regiao-intermediaria' => { 'UF' => { 'sigla' => 'MT' } } } }
  end

  it 'reads the municipalities by name, with or without a microregion' do
    rows = described_class.parse(JSON.generate([older, newer]))

    expect(rows).to eq([
      { 'code' => '5101837', 'name' => 'Boa Esperança do Norte', 'stateCode' => 'MT' },
      { 'code' => '3550308', 'name' => 'São Paulo', 'stateCode' => 'SP' }
    ])
    expect(JSON.parse(described_class.render(rows))).to eq(rows)
  end

  it 'rejects a municipality without a state and a repeated one' do
    expect { described_class.parse(JSON.generate([older.merge('microrregiao' => nil)])) }.to raise_error(/unexpected municipality/)
    expect { described_class.parse(JSON.generate([older, older])) }.to raise_error(/repeats/)
  end
end
