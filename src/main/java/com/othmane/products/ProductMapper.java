package com.othmane.products;

import org.mapstruct.Mapper;

import java.util.List;

@Mapper(componentModel = "spring")
public interface ProductMapper {

    Product toDomain(ProductDTO dto);

    List<ProductDTO> toDomain(List<Product> all);
}
