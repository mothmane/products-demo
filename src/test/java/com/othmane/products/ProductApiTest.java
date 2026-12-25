package com.othmane.products;


import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureRestTestClient;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.client.RestTestClient;

@AutoConfigureRestTestClient
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
class ProductApiTest {

    @Autowired
    RestTestClient restTestClient;

    @Test
    void add_a_product_should_return_code_200() {
        String product = """
                {
                  "id": "3f1c2a7e-8b4d-4e9a-9c1f-2d5b6a7e8f90",
                  "label": "Keyboard",
                  "price": 49.99,
                  "quantity": 10
                }
                """;

        this.restTestClient
                .post()
                .uri("/products")
                .contentType(MediaType.APPLICATION_JSON)
                .body(product)
                .exchange()
                .expectStatus().isOk();
    }


    @Test
    void get_a_product_should_return_code_200_and_list_of_products() {
        String product = """
                {
                  "id": "3f1c2a7e-8b4d-4e9a-9c1f-2d5b6a7e8f90",
                  "label": "Keyboard",
                  "price": 49.99,
                  "quantity": 10
                }
                """;

        this.restTestClient
                .post()
                .uri("/products")
                .contentType(MediaType.APPLICATION_JSON)
                .body(product)
                .exchange()
                .expectStatus().isOk();

        this.restTestClient
                .get()
                .uri("/products")
                .exchange()
                .expectStatus()
                .isOk()
                .expectBody()
                .jsonPath(".id").isEqualTo("3f1c2a7e-8b4d-4e9a-9c1f-2d5b6a7e8f90")
                .jsonPath(".label").isEqualTo("Keyboard")
                .jsonPath(".price").isEqualTo(49.99)
                .jsonPath(".quantity").isEqualTo(10);
    }

}
