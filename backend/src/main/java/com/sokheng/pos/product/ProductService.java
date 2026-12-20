package com.sokheng.pos.product;

import java.util.List;

import org.springframework.stereotype.Service;

@Service
public class ProductService {
    public List<Product> getProducts() {
        return List.of(
            new Product(1L, "Product 1", new java.math.BigDecimal("10.99"), 100),
            new Product(2L, "Product 2", new java.math.BigDecimal("19.99"), 50),
            new Product(3L, "Product 3", new java.math.BigDecimal("5.99"), 200)
        );
    }
}
