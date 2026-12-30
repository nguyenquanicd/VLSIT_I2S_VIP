// SPDX-License-Identifier: Apache-2.0


task automatic transfer_block(
  input int unsigned bits_per_word, slot_bits, left_justified,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status
);
  status=0; responses.delete();
  begin : execute_block
  logic [31:0] value;
  if(!words.size() || words.size()%2 || bits_per_word<8 || bits_per_word>32 ||
     slot_bits<bits_per_word || slot_bits>32) begin status=1; return; end
  if(!left_justified && ws==1) begin ws=0; sd=0; tick(); bclk=1; tick(); bclk=0; end
  foreach(words[i]) begin
    value=0;
    for(int j=0;j<slot_bits;j++) begin
      if(left_justified) ws=i[0]; else ws=(j==slot_bits-1)?!i[0]:i[0];
      sd=j<bits_per_word?words[i][bits_per_word-j-1]:0;
      tick(); bclk=1;
      if(j<bits_per_word) value[bits_per_word-j-1]=sd_in;
      tick(); bclk=0;
    end
    responses.push_back(value);
  end
  end
endtask
