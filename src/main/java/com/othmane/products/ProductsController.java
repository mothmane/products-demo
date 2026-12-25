package com.othmane.products;


import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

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

    @GetMapping
    public List<ProductDTO> findAll(){
        return this.productMapper.toDomain(this.productService.findAll());
    }

    @DeleteMapping("/{id}")
    public void delete(@PathVariable UUID id){
        this.productService.delete(id);
    }
}
