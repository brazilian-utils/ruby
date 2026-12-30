require 'spec_helper'
require_relative '../../scripts/data/legal_nature'

RSpec.describe Datasets::LegalNature do
  let(:category) { { 'code' => '2', 'description' => 'Entidades Empresariais' } }
  let(:current) do
    {
      'inForce' => [{ 'code' => '2011', 'description' => 'Antiga', 'category' => category, 'legacy' => false }],
      'retired' => [{ 'code' => '2076', 'description' => 'Extinta', 'category' => category, 'legacy' => true, 'currentCode' => '2070' }]
    }
  end

  it 'reads the lines of the PDF by their position' do
    text = "BT 1 0 0 1 90 10 Tm (Empresa P\\372blica \\(x\\)) Tj ET BT 1 0 0 1 40 10 Tm [(201-)-5(1 - )] TJ ET BT 1 0 0 1 40 20 Tm (Topo) Tj ET"
    pdf = "%PDF\nstream\r\n".b + Zlib::Deflate.deflate(text) + "\r\nendstream\nstream\nabc\nendstream".b

    expect(described_class.extract_lines(pdf)).to eq(['Topo', '201-1 - Empresa Pública (x)'])
  end

  it 'reads the codes and fixes the known typo' do
    lines = ['2. Entidades', ' 201-1 - Empresa  Pública ', '328-0 - Frente Plebiscitária ou Referendaria']

    expect(described_class.parse(lines)).to eq('2011' => 'Empresa Pública', '3280' => 'Frente Plebiscitária ou Referendária')
  end

  it 'updates the codes in force and keeps the retired ones' do
    data = JSON.parse(described_class.render({ '2038' => 'Nova', '2011' => 'Empresa Pública' }, current))

    expect(data['inForce'].map { |nature| nature.values_at('code', 'description', 'category') }).to eq(
      [['2011', 'Empresa Pública', category], ['2038', 'Nova', category]]
    )
    expect(data['retired']).to eq(current['retired'])
  end

  it 'never drops a code' do
    expect { described_class.render({ '2038' => 'Nova' }, current) }.to raise_error(/Move the codes 2011/)
  end
end
