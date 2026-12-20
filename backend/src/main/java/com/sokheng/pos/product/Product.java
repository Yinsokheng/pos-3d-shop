package com.sokheng.pos.product;

import java.math.BigDecimal;

public record Product(
    Long id,
    String name,
    BigDecimal price,
    int stockQuantity
) {
}
