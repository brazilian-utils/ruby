require 'spec_helper'
require_relative '../../scripts/data/cest'

RSpec.describe Datasets::CEST do
  def row(*cells, style: 'Tabela')
    "<tr>\n#{cells.map { |cell| "<td><p class=\"#{style}\">#{cell}</p></td>" }.join}</tr>"
  end

  def page(annexes)
    (['I'] + described_class::GOODS).map do |numeral|
      "<p class=\"A6-1Subtitulo\" align=\"center\">ANEXO #{numeral}</p><table>#{annexes[numeral]}</table>"
    end.join
  end

  let(:segments) { row('1.0', 'Autope&ccedil;as', '01') + row('2.0', 'Bebidas', '02') }

  it 'reads the wording in force of the segments and goods' do
    goods = row('1.0', '01.001.00', '3815', 'Catalisadores &amp; <b>outros</b>;') +
            row('Redação anterior dada pelo Conv. 1/19', style: 'Remissao') +
            row('1.0', '01.001.00', '3815', 'Antiga') +
            row('2.0', '01.002.00', '3917', 'Também antiga', style: 'verde') +
            row('2.0', '01.002.00', '3917', 'Tubos.') +
            row('3.0', '01.003.00', '4016', 'REVOGADO')

    expect(described_class.parse(page('I' => segments, 'II' => goods))).to eq(
      'segments' => { '01' => 'Autopeças', '02' => 'Bebidas' },
      'codes' => { '0100100' => 'Catalisadores & outros', '0100200' => 'Tubos' }
    )
  end

  it 'rejects a code in force twice, or of another segment' do
    good = row('1.0', '01.001.00', '3815', 'A')

    expect { described_class.parse(page('I' => segments, 'II' => good * 2)) }.to raise_error(/in force twice/)
    expect { described_class.parse(page('I' => segments, 'II' => good + row('1', '02.001.00', '1', 'B'))) }
      .to raise_error(/segment of the annex II/)
  end

  it 'rejects a change that is not in force yet' do
    note = '<p>Nova redação dada, efeitos a partir de 1º.02.27.</p>'
    html = page('I' => segments, 'III' => note)

    expect { described_class.parse(html, Date.new(2027, 1, 31)) }.to raise_error(/Annex III .* 1º.02.27/)
    expect(described_class.parse(html, Date.new(2027, 2, 1))['codes']).to eq({})
  end

  it 'rejects a page without the annexes' do
    expect { described_class.parse('<html></html>') }.to raise_error(/lost the annexes I, II/)
  end
end
