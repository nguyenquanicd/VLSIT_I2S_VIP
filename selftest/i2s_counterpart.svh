// Expected constructor values only. No DUT behavior.
class i2s_counterpart;
  static function bit matches(input i2s_item item);
    return {item.left, item.right} === 32'd65538;
  endfunction
endclass
