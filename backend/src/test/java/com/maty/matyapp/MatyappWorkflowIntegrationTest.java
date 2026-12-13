package com.maty.matyapp;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class MatyappWorkflowIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void fullSpicePrototypingIterationAndValidatedProductsWorkflow() throws Exception {
        // 1. Sync-create M. Maty account by phone + password (mimics first manual sync from mobile)
        MvcResult syncRes = mockMvc.perform(post("/api/v1/auth/sync-account")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"fullName":"M. Maty","phone":"+2250700112233","password":"maty1234","role":"ADMIN"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.token").isNotEmpty())
                .andExpect(jsonPath("$.created").value(true))
                .andReturn();

        // Subsequent login with phone + password works
        MvcResult loginRes = mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"phone":"+2250700112233","password":"maty1234"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.token").isNotEmpty())
                .andReturn();

        String adminToken = objectMapper.readTree(loginRes.getResponse().getContentAsString())
                .get("token").asText();

        // 2. Create two new ingredients
        String ing1Id = createIngredient(adminToken, "Cannelle de Ceylan", "EPICE");
        String ing2Id = createIngredient(adminToken, "Muscade Râpée", "EPICE");

        // 3. Create Product v1 combining both ingredients
        MvcResult prodV1Res = mockMvc.perform(post("/api/v1/products")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "Mélange Douceur Maty",
                                  "category": "Sucré-Salé",
                                  "description": "Recette initiale v1",
                                  "targetWeightGrams": 100,
                                  "ingredients": [
                                    {"ingredientId": "%s", "quantity": 60, "unit": "G"},
                                    {"ingredientId": "%s", "quantity": 40, "unit": "G"}
                                  ]
                                }
                                """.formatted(ing1Id, ing2Id)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.version").value(1))
                .andExpect(jsonPath("$.ingredients.length()").value(2))
                .andReturn();

        String productV1Id = objectMapper.readTree(prodV1Res.getResponse().getContentAsString())
                .get("id").asText();

        // 4. Create Prototype v1 with Product v1
        MvcResult protoV1Res = mockMvc.perform(post("/api/v1/prototypes")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "Campagne Douceur",
                                  "objective": "Tester l'équilibre cannelle / muscade",
                                  "blindTest": true,
                                  "products": [
                                    {"productId": "%s", "sampleLabel": "Échantillon A"}
                                  ]
                                }
                                """.formatted(productV1Id)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.version").value(1))
                .andReturn();

        JsonNode protoV1Json = objectMapper.readTree(protoV1Res.getResponse().getContentAsString());
        String protoV1Id = protoV1Json.get("id").asText();
        String protoProductV1Id = protoV1Json.get("products").get(0).get("id").asText();

        // 5. Create tester by phone and assign Prototype v1
        MvcResult createTesterRes = mockMvc.perform(post("/api/v1/testers")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"fullName":"Awa Koné","phone":"+2250700998877"}
                                """))
                .andExpect(status().isCreated())
                .andReturn();
        String testerId = objectMapper.readTree(createTesterRes.getResponse().getContentAsString())
                .get("id").asText();

        MvcResult assignRes = mockMvc.perform(post("/api/v1/prototypes/" + protoV1Id + "/assignments")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "testerIds": ["%s"],
                                  "deliveryChannel": "BOTH"
                                }
                                """.formatted(testerId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$[0].accessCode").isNotEmpty())
                .andReturn();

        String accessCode = objectMapper.readTree(assignRes.getResponse().getContentAsString())
                .get(0).get("accessCode").asText();

        // 6. Tester submits feedback via access code (no login required for code flow)
        mockMvc.perform(get("/api/v1/assignments/code/" + accessCode))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.samples[0].displayName").value("Échantillon A"));

        mockMvc.perform(post("/api/v1/assignments/code/" + accessCode + "/reviews")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "prototypeProductId": "%s",
                                  "overallRating": 3,
                                  "aromaRating": 4,
                                  "tasteRating": 3,
                                  "spiceLevelRating": 3,
                                  "visualRating": 4,
                                  "textureRating": 4,
                                  "purchaseIntent": "MAYBE",
                                  "weaknesses": "Un peu trop de muscade",
                                  "suggestions": "Passer à 75g cannelle et 25g muscade en v2"
                                }
                                """.formatted(protoProductV1Id)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.overallRating").value(3));

        // Verify analytics on Prototype v1
        mockMvc.perform(get("/api/v1/prototypes/" + protoV1Id + "/analytics")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalReviews").value(1))
                .andExpect(jsonPath("$.products[0].avgOverall").value(3.0));

        // 7. Create Product v2 based on tester feedback
        MvcResult prodV2Res = mockMvc.perform(post("/api/v1/products/" + productV1Id + "/new-version")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "iterationNotes": "Ajustement 75/25 suite aux retours testeurs",
                                  "ingredients": [
                                    {"ingredientId": "%s", "quantity": 75, "unit": "G"},
                                    {"ingredientId": "%s", "quantity": 25, "unit": "G"}
                                  ]
                                }
                                """.formatted(ing1Id, ing2Id)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.version").value(2))
                .andExpect(jsonPath("$.parentProductId").value(productV1Id))
                .andReturn();

        String productV2Id = objectMapper.readTree(prodV2Res.getResponse().getContentAsString())
                .get("id").asText();

        // 8. Create Prototype v2 with Product v2 and auto-copy previous testers
        MvcResult protoV2Res = mockMvc.perform(post("/api/v1/prototypes/" + protoV1Id + "/new-version")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "iterationNotes": "Itération v2 avec moins de muscade",
                                  "copyPreviousTesters": true,
                                  "products": [
                                    {"productId": "%s", "sampleLabel": "Échantillon A-v2"}
                                  ]
                                }
                                """.formatted(productV2Id)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.version").value(2))
                .andExpect(jsonPath("$.assignmentCount").value(1))
                .andReturn();

        JsonNode protoV2Json = objectMapper.readTree(protoV2Res.getResponse().getContentAsString());
        String protoV2Id = protoV2Json.get("id").asText();
        String protoProductV2Id = protoV2Json.get("products").get(0).get("id").asText();

        // 9. Validate Product v2 -> moves to "Produits OK"
        mockMvc.perform(post("/api/v1/prototypes/" + protoV2Id + "/products/" + protoProductV2Id + "/decision")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "decision": "VALIDATED",
                                  "notes": "Approuvé à l'unanimité en v2"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.decision").value("VALIDATED"))
                .andExpect(jsonPath("$.productStatus").value("VALIDATED"));

        // 10. Verify it is now listed in "Produits OK"
        MvcResult validatedRes = mockMvc.perform(get("/api/v1/products/validated")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();

        JsonNode validatedList = objectMapper.readTree(validatedRes.getResponse().getContentAsString());
        boolean found = false;
        for (JsonNode item : validatedList) {
            if (productV2Id.equals(item.get("id").asText())) {
                found = true;
                assertThat(item.get("version").asInt()).isEqualTo(2);
                assertThat(item.get("status").asText()).isEqualTo("VALIDATED");
            }
        }
        assertThat(found).isTrue();

        // 11. Verify SUPERVISOR role can access global reviews and validated products
        MvcResult supRes = mockMvc.perform(post("/api/v1/auth/sync-account")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"fullName":"Superviseur Qualité","phone":"+2250700556677","password":"sup1234","role":"SUPERVISOR"}
                                """))
                .andExpect(status().isOk())
                .andReturn();
        String supToken = objectMapper.readTree(supRes.getResponse().getContentAsString())
                .get("token").asText();

        mockMvc.perform(get("/api/v1/reviews")
                        .header("Authorization", "Bearer " + supToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1));
    }

    private String createIngredient(String token, String name, String category) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/v1/ingredients")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "%s",
                                  "category": "%s",
                                  "defaultUnit": "G",
                                  "unitCost": 0.02
                                }
                                """.formatted(name, category)))
                .andExpect(status().isCreated())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).get("id").asText();
    }
}
