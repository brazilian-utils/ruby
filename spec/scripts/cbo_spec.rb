require 'spec_helper'
require 'digest'
require_relative '../../scripts/data/cbo'

RSpec.describe Datasets::CBO do
  it 'reads code and title' do
    expect(described_class.parse("CODIGO;TITULO\r\n010105;Oficial general; da aeronáutica\r\n1;x\r\n\r\n")).to eq(
      '010105' => 'Oficial general; da aeronáutica'
    )
  end

  it 'rejects another header' do
    expect { described_class.parse("<html>\n") }.to raise_error(/header/)
  end

  it 'has in the gem every occupation of the official file' do
    bytes = File.binread(described_class::FILE)
    titles = described_class.parse(bytes.dup.force_encoding('ISO-8859-1').encode('UTF-8'))

    expect(Digest::SHA256.hexdigest(bytes)).to eq(described_class::SHA256)
    expect(titles.length).to be >= described_class::MINIMUM
    expect(titles.keys - Datasets.read('cbo.json').keys).to eq([])
  end
end
