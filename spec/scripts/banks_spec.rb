require 'spec_helper'
require_relative '../../scripts/data/banks'

RSpec.describe Datasets::Banks do
  let(:header) { "\uFEFFISPB,Nome_Reduzido,Número_Código,Participa_da_Compe,Acesso_Principal,Nome_Extenso,Início_da_Operação\r\n" }

  it 'reads the participants that have a COMPE code' do
    csv = "#{header}00000000,BCO,001,Sim,RSFN,\"Banco, S.A. \",22/04/2002\r\n" \
          "00038166,BACEN,n/a,Não,RSFN,Banco Central,22/04/2002\r\n00000001,Z,0,Não,RSFN,Zero,x\r\n"

    expect(described_class.parse(csv)).to eq('001' => { 'code' => '001', 'ispb' => '00000000', 'name' => 'Banco, S.A.' })
  end

  it 'rejects another header and an invalid ISPB' do
    expect { described_class.parse("a,b\n") }.to raise_error(/header/)
    expect { described_class.parse("#{header}123,B,1,Sim,x,Banco,x\n") }.to raise_error('123 is not an ISPB')
  end

  it 'keeps the banks the gem already has' do
    current = [{ 'code' => '001', 'ispb' => '00000000', 'name' => 'Antigo' }]
    official = { '001' => { 'code' => '001', 'ispb' => '00000000', 'name' => 'Novo' }, '002' => { 'code' => '002' } }

    content = nil
    expect { content = described_class.render(official, current) }.to output(/1 new/).to_stdout
    expect(JSON.parse(content)).to eq([current.first, { 'code' => '002' }])
  end
end
