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
    output logic [31:0] captured[$],output int unsigned status,
    input bit [31:0] drive_words[$]={});
  int unsigned chunks,frames,per_frame,rx_chunks;
  longint unsigned frame_bits;
  status=1; captured.delete();
  if(!channels || !width || width>slot_width || slot_width>32'h7fffffff ||
     (!sync_bits && channels!=2) || !samples.size()) return;
  if(drive_words.size() && drive_words.size()!=samples.size()) return;
  if(shared_sd && (!drive_words.size() || width!=slot_width || !lsb || right_align)) return;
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
  bclk=invert_bclk; sd=0; sd_oe=!shared_sd; ws=inverted^(sync_bits==0); capture_phase(); launch_phase();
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
        sd=0; sd_oe=!shared_sd;
        if(enabled && at>=0 && at<width) begin
          sd=samples[word_no][index%32];
          if(shared_sd) sd_oe=drive_words[word_no][index%32];
        end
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
  sd=0; sd_oe=!shared_sd; ws=inverted^(sync_bits==0); status=0;
endtask


// Full-slot samples are packed in chronological order, first bit at bit 0.
// An empty raw queue requests layout only, without clocking the link.
int unsigned shared_result_slots[$];
function automatic int unsigned decode_slot_returns(input int unsigned channels,slot_width,
    input int unsigned widths[$],input bit rights[$],lsbs[$],input bit [31:0] routes[$],
    input bit check_release,input logic [31:0] raw[$],output int owners[$],
    output int unsigned offsets[$],output logic [31:0] captured[$],output bit [2:0] flags[$],
    input bit allow_split_slots=0,input int unsigned return_bit_offsets[$]={});
  int unsigned stride,groups,frames,per_frame;
  int map_q[$];
  int unsigned starts[$],slots_q[$],slot_entries[$],peer_starts[$];
  bit [63:0] peer_order[$];
  bit bad;
  longint unsigned next_offset;
  shared_result_slots.delete();
  owners.delete(); offsets.delete(); captured.delete(); flags.delete();
  if(!channels || !slot_width || slot_width>32'h7fffffff || !widths.size() ||
     widths.size()!=rights.size() || widths.size()!=lsbs.size() ||
     (return_bit_offsets.size() && return_bit_offsets.size()!=widths.size())) return 1;
  groups=(channels-1)/32+1; stride=(slot_width-1)/32+1;
  if(64'(groups)*widths.size()!=routes.size() || 64'(channels)*stride>=32'h7fffffff) return 1;
  per_frame=channels*stride;
  if(raw.size()%per_frame) return 1;
  frames=raw.size()/per_frame;
  foreach(widths[i]) begin
    int unsigned first;
    if($isunknown(widths[i]) || !widths[i] || widths[i]>slot_width) return 1;
    first=return_bit_offsets.size()?return_bit_offsets[i]:(rights[i]?slot_width-widths[i]:0);
    if($isunknown(first) || first>slot_width-widths[i]) return 1;
    peer_starts.push_back(first);
    peer_order.push_back({first,32'(i)});
  end
  peer_order.sort();
  starts.push_back(0);
  for(int ch=0;ch<channels;ch++) begin
    int unsigned covered_until;
    covered_until=0;
    slot_entries.push_back(map_q.size());
    foreach(peer_order[k]) begin
      int src;
      src=int'(peer_order[k][31:0]);
      if(!routes[src*groups+ch/32][ch%32]) continue;
      if((!allow_split_slots && covered_until!=0) || peer_starts[src]<covered_until)
        return 2;
      covered_until=peer_starts[src]+widths[src];
      next_offset=64'(starts[$])+(widths[src]-1)/32+1;
      if(next_offset>=32'h7fffffff) return 1;
      map_q.push_back(src);
      starts.push_back(int'(next_offset));
      slots_q.push_back(ch);
    end
    if(slot_entries[$]==map_q.size()) begin
      map_q.push_back(-1);
      starts.push_back(starts[$]);
      slots_q.push_back(ch);
    end
  end
  slot_entries.push_back(map_q.size());
  if(64'(frames)*starts[$]>32'h7fffffff || 64'(frames)*map_q.size()>32'h7fffffff) return 1;
  owners=map_q; offsets=starts; shared_result_slots=slots_q;
  bad=0;
  for(int f=0;f<frames;f++) begin
    for(int ch=0;ch<channels;ch++) begin
      bit release_fault;
      int raw_base;
      release_fault=0;
      raw_base=(f*channels+ch)*stride;
      if(check_release) begin
        int unsigned cursor;
        cursor=0;
        for(int w=slot_entries[ch];w<slot_entries[ch+1];w++) begin
          int src;
          src=map_q[w];
          if(src<0) continue;
          for(int j=cursor;j<peer_starts[src];j++)
            if(raw[raw_base+j/32][j%32]!==1'bz) release_fault=1;
          cursor=peer_starts[src]+widths[src];
        end
        for(int j=cursor;j<slot_width;j++)
          if(raw[raw_base+j/32][j%32]!==1'bz) release_fault=1;
      end
      for(int w=slot_entries[ch];w<slot_entries[ch+1];w++) begin
        int src,first,n,base;
        bit [2:0] fault;
        src=map_q[w]; fault=0; first=0; n=0;
        base=captured.size();
        if(src>=0) begin
          n=widths[src];
          first=peer_starts[src];
          repeat(starts[w+1]-starts[w]) captured.push_back(0);
          for(int j=0;j<n;j++) begin
            logic sample_bit;
            int idx,serial_bit;
            serial_bit=first+j; idx=lsbs[src]?j:n-1-j;
            sample_bit=raw[raw_base+serial_bit/32][serial_bit%32];
            captured[base+idx/32][idx%32]=sample_bit;
            if(sample_bit===1'bx) fault[0]=1;
            if(sample_bit===1'bz) fault[1]=1;
          end
        end
        if(w==slot_entries[ch]) fault[2]=release_fault;
        flags.push_back(fault);
        if(fault) bad=1;
      end
    end
  end
  return bad?3:0;
endfunction

task automatic tdm_shared(input int unsigned channels,width,slot_width,sync_bits,
    input bit delayed,inverted,right_align,lsb,
    input bit [31:0] masks[$],input logic [31:0] samples[$],
    input int unsigned widths[$],input bit rights[$],lsbs[$],input bit [31:0] routes[$],
    input bit check_release,output int owners[$],output int unsigned offsets[$],
    output logic [31:0] captured[$],output bit [2:0] flags[$],output int unsigned status,
    input bit allow_split_slots=0,input int unsigned return_bit_offsets[$]={});
  logic [31:0] raw[$];
  bit [31:0] all_slots[$];
  status=decode_slot_returns(channels,slot_width,widths,rights,lsbs,routes,check_release,
                             raw,owners,offsets,captured,flags,allow_split_slots,return_bit_offsets);
  if(status) return;
  tdm_duplex(channels,width,slot_width,sync_bits,delayed,inverted,right_align,lsb,
             masks,samples,slot_width,0,1,all_slots,raw,status);
  if(status) return;
  status=decode_slot_returns(channels,slot_width,widths,rights,lsbs,routes,check_release,
                             raw,owners,offsets,captured,flags,allow_split_slots,return_bit_offsets);
endtask

task automatic slot_stream(input int unsigned channels,slot_width,sync_bits,
    input bit delayed,inverted,input int unsigned tx_widths[$],
    input bit tx_rights[$],tx_lsbs[$],input logic [31:0] samples[$],
    input int unsigned rx_widths[$],input bit rx_rights[$],rx_lsbs[$],
    input bit check_release,output int unsigned offsets[$],
    output logic [31:0] captured[$],output bit [2:0] flags[$],output int unsigned status);
  logic [31:0] outgoing[$],incoming[$];
  bit [31:0] all_slots[$],drive_words[$];
  int unsigned count,stride,cursor;
  longint unsigned words;
  status=1; offsets.delete(); captured.delete(); flags.delete();
  count=tx_widths.size();
  if(!channels || !slot_width || slot_width>32'h7fffffff || !count ||
     (!sync_bits && channels!=2) || sync_bits>=64'(channels)*slot_width) return;
  if(count%channels || tx_rights.size()!=count || tx_lsbs.size()!=count ||
     rx_widths.size()!=count || rx_rights.size()!=count || rx_lsbs.size()!=count) return;
  stride=(slot_width-1)/32+1;
  if(64'(count)*stride>=32'h7fffffff) return;
  words=0;
  foreach(tx_widths[i]) begin
    int tx_first,rx_first;
    if(tx_widths[i]>slot_width || rx_widths[i]>slot_width) return;
    tx_first=tx_rights[i]?slot_width-tx_widths[i]:0;
    rx_first=rx_rights[i]?slot_width-rx_widths[i]:0;
    if(shared_sd && tx_widths[i] && rx_widths[i] &&
       tx_first<rx_first+rx_widths[i] && rx_first<tx_first+tx_widths[i]) return;
    words+=(tx_widths[i]+31)/32;
  end
  if(words!=samples.size()) return;

  // Reuse the full-slot LSB-first transport so WS lookahead crosses frame boundaries.
  cursor=0;
  foreach(tx_widths[i]) begin
    int n,first;
    n=tx_widths[i]; first=tx_rights[i]?slot_width-n:0;
    repeat(stride) begin
      outgoing.push_back(0);
      if(shared_sd) drive_words.push_back(0);
    end
    for(int j=0;j<n;j++) begin
      int k;
      k=tx_lsbs[i]?j:n-1-j;
      if(shared_sd) drive_words[i*stride+(first+j)/32][(first+j)%32]=1;
      outgoing[i*stride+(first+j)/32][(first+j)%32]=samples[cursor+k/32][k%32];
    end
    cursor+=(tx_widths[i]+31)/32;
  end
  tdm_duplex(channels,slot_width,slot_width,sync_bits,delayed,inverted,0,1,
             all_slots,outgoing,slot_width,0,1,all_slots,incoming,status,drive_words);
  if(status) return;
  offsets.push_back(0);
  foreach(rx_widths[i]) begin
    int n,first,base;
    bit [2:0] fault;
    n=rx_widths[i]; first=rx_rights[i]?slot_width-n:0;
    base=captured.size(); fault=0;
    repeat((rx_widths[i]+31)/32) captured.push_back(0);
    for(int j=0;j<slot_width;j++) begin
      logic v;
      v=incoming[i*stride+j/32][j%32];
      if(j>=first && j<first+n) begin
        int k;
        k=rx_lsbs[i]?j-first:n-1-(j-first);
        captured[base+k/32][k%32]=v;
        if(v===1'bx) fault[0]=1;
        if(v===1'bz) fault[1]=1;
      end else if(check_release && (!shared_sd || !drive_words[i*stride+j/32][j%32]) &&
                  v!==1'bz) fault[2]=1;
      else if(check_release && shared_sd && drive_words[i*stride+j/32][j%32] &&
              v!==outgoing[i*stride+j/32][j%32]) fault[0]=1;
    end
    offsets.push_back(captured.size());
    flags.push_back(fault);
    if(fault) status=3;
  end
endtask
