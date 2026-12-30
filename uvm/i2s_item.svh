class i2s_item extends uvm_sequence_item;
  `uvm_object_utils(i2s_item)
  rand bit [15:0] left;
  rand bit [15:0] right;
  logic [31:0] result;
  typedef enum {NO_FAULT,UNKNOWN_DATA} injection_e;
   injection_e inj=NO_FAULT;
   string exp_chk_id;
   bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_bits_per_word = 16;
  int unsigned opt_slot_bits = 16;
  int unsigned opt_left_justified = 0;
  typedef enum {OK,ERROR,ABORTED_BY_RESET,TIMEOUT} completion_e;
  completion_e completion;
  time started,finished;
  virtual function void do_copy(uvm_object rhs);
    i2s_item source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    inj=source.inj; exp_chk_id=source.exp_chk_id;
    left=source.left;
    right=source.right;
    result=source.result;
    aborted=source.aborted;
    extended_mode=source.extended_mode;
    words=source.words;
    masks=source.masks;
    responses=source.responses;
    status=source.status;
    opt_bits_per_word=source.opt_bits_per_word;
    opt_slot_bits=source.opt_slot_bits;
    opt_left_justified=source.opt_left_justified;
    completion=source.completion;
    started=source.started;
    finished=source.finished;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_item other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(extended_mode!=other.extended_mode) return 0;
    if(extended_mode) begin
      if(words!==other.words) return 0;
      if(masks!==other.masks) return 0;
      if(responses!==other.responses) return 0;
      if(opt_bits_per_word!==other.opt_bits_per_word) return 0;
      if(opt_slot_bits!==other.opt_slot_bits) return 0;
      if(opt_left_justified!==other.opt_left_justified) return 0;
    end else begin
      if(left!==other.left) return 0;
      if(right!==other.right) return 0;
      if(result!==other.result) return 0;
    end
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="i2s_item";
    text={text,$sformatf(" left=%0h",left)};
    text={text,$sformatf(" right=%0h",right)};
    text={text,$sformatf(" result=%0h",result)};
    text={text,$sformatf(" aborted=%0h",aborted)};
    text={text,$sformatf(" extended_mode=%0h",extended_mode)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    foreach(masks[i]) text={text,$sformatf(" masks[%0d]=%0h",i,masks[i])};
    foreach(responses[i]) text={text,$sformatf(" responses[%0d]=%0h",i,responses[i])};
    text={text,$sformatf(" status=%0h",status)};
    text={text,$sformatf(" opt_bits_per_word=%0h",opt_bits_per_word)};
    text={text,$sformatf(" opt_slot_bits=%0h",opt_slot_bits)};
    text={text,$sformatf(" opt_left_justified=%0h",opt_left_justified)};
    text={text,$sformatf(" completion=%0h",completion)};
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("left",left,$bits(left),UVM_HEX);
    recorder.record_field("right",right,$bits(right),UVM_HEX);
    recorder.record_field("result",result,$bits(result),UVM_HEX);
    recorder.record_field("aborted",aborted,$bits(aborted),UVM_HEX);
    recorder.record_field("extended_mode",extended_mode,$bits(extended_mode),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    foreach(masks[i]) recorder.record_field($sformatf("masks[%0d]",i),masks[i],$bits(masks[i]),UVM_HEX);
    foreach(responses[i]) recorder.record_field($sformatf("responses[%0d]",i),responses[i],$bits(responses[i]),UVM_HEX);
    recorder.record_field("status",status,$bits(status),UVM_HEX);
    recorder.record_field("opt_bits_per_word",opt_bits_per_word,$bits(opt_bits_per_word),UVM_HEX);
    recorder.record_field("opt_slot_bits",opt_slot_bits,$bits(opt_slot_bits),UVM_HEX);
    recorder.record_field("opt_left_justified",opt_left_justified,$bits(opt_left_justified),UVM_HEX);
    recorder.record_field("completion",completion,$bits(completion),UVM_HEX);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
  endfunction
  function new(string name="i2s_item");
    super.new(name);
    left=1; right=2;
  endfunction
endclass

class i2s_sample extends uvm_sequence_item;
  `uvm_object_utils(i2s_sample)
  logic bclk;
  logic ws;
  logic sd;
  logic sd_in;
  time stamp;
  function new(string name="i2s_sample"); super.new(name); endfunction
endclass
