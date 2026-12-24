package com.othmane.products;


import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/products")
@RequiredArgsConstructor
public class ProductsController {

    private final ProductService productService;
    private final ProductMapper productMapper;

    @PostMapping
    public void add(@RequestBody ProductDTO productDTO){

        this.productService.add(this.productMapper.toDomain(productDTO));
    }
}
