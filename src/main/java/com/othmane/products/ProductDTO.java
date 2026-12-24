package com.othmane.products;

import java.math.BigDecimal;
import java.util.UUID;

public record ProductDTO(UUID id, String label, BigDecimal price, Long quantity) {
}
