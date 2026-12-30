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
  if(!left_justified && ws==1) begin ws=0; sd=0; capture_phase(); launch_phase(); end
  foreach(words[i]) begin
    value=0;
    for(int j=0;j<slot_bits;j++) begin
      if(left_justified) ws=i[0]; else ws=(j==slot_bits-1)?!i[0]:i[0];
      sd=j<bits_per_word?words[i][bits_per_word-j-1]:0;
      capture_phase();
      if(j<bits_per_word) value[bits_per_word-j-1]=sd_in;
      launch_phase();
    end
    responses.push_back(value);
  end
  end
endtask


task automatic tdm_frame(input int unsigned width,input logic [31:0] slots[$],
                         output logic [31:0] received[$]);
  logic [31:0] v;
  if(width<1 || width>32) $fatal(1,"TDM width");
  received.delete(); bclk=invert_bclk; ws=0; tick();
  foreach(slots[i]) begin
    v=0;
    for(int j=width-1;j>=0;j--) begin
      ws=(i==0 && j==width-1); sd=slots[i][j]; capture_phase();
      v[j]=sd_in; launch_phase();
    end
    received.push_back(v);
  end
  ws=0;
endtask


// Word index grows from the least significant chunk of each sample.
// A frame sync can lead the first data bit by one clock without a gap.
task automatic tdm_stream(input int unsigned channels,width,slot_width,sync_bits,
    input bit delayed,inverted,right_align,lsb,
    input bit [31:0] masks[$],input logic [31:0] samples[$],
    output logic [31:0] captured[$],output int unsigned status);
  tdm_duplex(channels,width,slot_width,sync_bits,delayed,inverted,right_align,lsb,
             masks,samples,width,right_align,lsb,masks,captured,status);
endtask

task automatic tdm_duplex(input int unsigned channels,width,slot_width,sync_bits,
    input bit delayed,inverted,right_align,lsb,
    input bit [31:0] masks[$],input logic [31:0] samples[$],
    input int unsigned return_width,input bit return_right,return_lsb,
    input bit [31:0] return_masks[$],
    output logic [31:0] captured[$],output int unsigned status);
  int unsigned chunks,frames,per_frame,rx_chunks;
  longint unsigned frame_bits;
  status=1; captured.delete();
  if(!channels || !width || width>slot_width || slot_width>32'h7fffffff ||
     (!sync_bits && channels!=2) || !samples.size()) return;
  chunks=(width-1)/32+1;
  frame_bits=64'(channels)*slot_width;
  if(sync_bits>=frame_bits || 64'(channels)*chunks>samples.size()) return;
  if(masks.size() && masks.size()!=(channels-1)/32+1) return;
  per_frame=chunks*channels;
  if(samples.size()%per_frame) return;
  frames=samples.size()/per_frame;
  if(!return_width || return_width>slot_width ||
     (return_masks.size() && return_masks.size()!=(channels-1)/32+1)) return;
  rx_chunks=(return_width-1)/32+1;
  if(64'(frames)*channels*rx_chunks>32'h7fffffff) return;
  repeat(frames*channels*rx_chunks) captured.push_back(0);
  // Supply an inactive sync sample even between separately submitted calls.
  bclk=invert_bclk; sd=0; ws=inverted^(sync_bits==0); capture_phase(); launch_phase();
  if(delayed) begin ws=inverted^(sync_bits!=0); capture_phase(); launch_phase(); end
  for(int f=0;f<frames;f++) begin
    for(int ch=0;ch<channels;ch++) begin
      bit enabled;
      enabled=!masks.size() || masks[ch/32][ch%32];
      for(int j=0;j<slot_width;j++) begin
        longint unsigned phase_no;
        int at,index,word_no;
        phase_no=64'(ch)*slot_width+j+delayed;
        if(sync_bits) ws=inverted^((phase_no<sync_bits) || (phase_no==frame_bits && f+1<frames));
        else ws=inverted^((phase_no>=slot_width) && (phase_no<frame_bits || f+1==frames));
        at=j-(right_align?slot_width-width:0);
        index=lsb?at:int'(width)-1-at;
        word_no=f*per_frame+ch*chunks+index/32;
        sd=0;
        if(enabled && at>=0 && at<width) sd=samples[word_no][index%32];
        capture_phase();
        at=j-(return_right?slot_width-return_width:0);
        if(at>=0 && at<return_width &&
           (!return_masks.size() || return_masks[ch/32][ch%32])) begin
          index=return_lsb?at:int'(return_width)-1-at;
          word_no=(f*channels+ch)*rx_chunks+index/32;
          captured[word_no][index%32]=sd_in;
        end
        launch_phase();
      end
    end
  end
  sd=0; ws=inverted^(sync_bits==0); status=0;
endtask
