// item_done releases the completed, reset-aborted or timed-out request.
class i2s_driver extends uvm_driver #(i2s_item);
  `uvm_component_utils(i2s_driver)
  i2s_cfg cfg;
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  virtual function void pre_drive(i2s_item item);
  endfunction
  virtual function void post_drive(i2s_item item);
  endfunction
  task run_phase(uvm_phase phase);
    i2s_service_item service;
    bit done,reset_seen;
    cfg.vif.idle();
    forever begin
      seq_item_port.get_next_item(req);
      done=0; reset_seen=0; req.started=$time; req.aborted=0;
      req.result='0;
      req.status=0;
      req.responses.delete();
      pre_drive(req);
      fork
        begin
          do cfg.vif.tick(); while(cfg.vif.rst_n!==1);
          fork
            begin
              if(req.inj!=i2s_item::NO_FAULT) begin
                cfg.vif.idle();
                req.exp_chk_id=i2s_chk_pkg::CHECK_ID;
                cfg.vif.sd='x;
                cfg.vif.capture_phase();
                cfg.vif.launch_phase();
                cfg.vif.idle();
              end else if($cast(service,req)) service.execute(cfg.vif);
              else if(req.extended_mode)
                cfg.vif.transfer_block(req.opt_bits_per_word, req.opt_slot_bits, req.opt_left_justified,
                                       req.words,req.masks,req.responses,req.status);
              else cfg.vif.transfer(req.left, req.right, req.result);
              done=1;
            end
            begin wait(cfg.vif.rst_n!==1); reset_seen=1; end
          join_any
          disable fork;
        end
        repeat(cfg.max_cycles) cfg.vif.sample_edge();
      join_any
      disable fork;
      req.finished=$time;
      req.aborted=!done;
      if(!done) req.completion=reset_seen?i2s_item::ABORTED_BY_RESET:i2s_item::TIMEOUT;
      else req.completion=req.status?i2s_item::ERROR:i2s_item::OK;
      if(!done) begin
        req.status=4;
        cfg.vif.idle();
        if(!reset_seen) `uvm_error("TIMEOUT","Transaction watchdog expired")
      end
      post_drive(req);
      seq_item_port.item_done();
    end
  endtask
endclass
