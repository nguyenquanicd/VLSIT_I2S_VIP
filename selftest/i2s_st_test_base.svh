class i2s_st_test_base;
  static function void check_defaults();
    i2s_item item=new();
    if (!i2s_counterpart::matches(item)) $fatal(1,"Default request changed");
  endfunction
endclass
