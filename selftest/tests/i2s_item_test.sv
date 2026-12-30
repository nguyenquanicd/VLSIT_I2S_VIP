module i2s_item_test;
  timeunit 1ns; timeprecision 1ps;
  import i2s_vip_pkg::*;
  initial begin
    i2s_item item;
    item=new();
    if ({item.left, item.right} !== 32'd65538)
      $fatal(1,"Default request changed");
  end
endmodule
