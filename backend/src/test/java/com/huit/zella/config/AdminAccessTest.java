package com.huit.zella.config;

import com.huit.zella.auth.CurrentUser;
import com.huit.zella.auth.JwtAccessTokenService;
import com.huit.zella.auth.OAuth2AuthenticationSuccessHandler;
import com.huit.zella.auth.RefreshSessionRepository;
import com.huit.zella.auth.UserService;
import com.huit.zella.cart.CartController;
import com.huit.zella.cart.CartService;
import com.huit.zella.inventory.InventoryAdjustmentRequest;
import com.huit.zella.inventory.InventoryController;
import com.huit.zella.inventory.InventoryService;
import org.junit.jupiter.api.Test;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.core.env.MapPropertySource;
import org.springframework.data.domain.Page;
import org.springframework.mock.web.MockServletContext;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.context.support.AnnotationConfigWebApplicationContext;
import org.springframework.web.servlet.config.annotation.EnableWebMvc;

import java.util.List;
import java.util.Map;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.user;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class AdminAccessTest {
    private static final String VALID_ADJUSTMENT = """
            {"reason":"Kiểm kê","items":[{"variantId":1,"expectedQuantity":5,"countedQuantity":6}]}
            """;

    @Configuration
    @EnableWebMvc
    @EnableWebSecurity
    @Import({SecurityConfig.class, ApiSecurityErrorHandler.class, TestEndpoints.class, InventoryController.class, CartController.class})
    static class Config {
        @Bean JwtAccessTokenService tokens() { return mock(JwtAccessTokenService.class); }

        @Bean UserService users() { return mock(UserService.class); }

        @Bean RefreshSessionRepository sessions() { return mock(RefreshSessionRepository.class); }

        @Bean OAuth2AuthenticationSuccessHandler oauth() { return mock(OAuth2AuthenticationSuccessHandler.class); }

        @Bean ClientRegistrationRepository clients() { return mock(ClientRegistrationRepository.class); }

        @Bean CartService cart() { return mock(CartService.class); }

        @Bean InventoryService inventory() {
            var inventory = mock(InventoryService.class);
            when(inventory.list(any(), any(), any(), any())).thenReturn(Page.empty());
            return inventory;
        }
    }

    @RestController
    static class TestEndpoints {
        @RequestMapping("/api/v1/**")
        String endpoint() { return "ok"; }

        @GetMapping("/api/v1/dashboard")
        @PreAuthorize("hasAuthority('DASHBOARD_VIEW')")
        public String dashboard() { return "ok"; }

        @PostMapping("/api/v1/order-return/1/approve")
        @PreAuthorize("hasAuthority('ORDER_RETURN_APPROVE')")
        public String privilegedAction() { return "ok"; }
    }

    @Test
    void adminCanReachBackOfficeWithGrantedPermissions() throws Exception {
        try (var context = new AnnotationConfigWebApplicationContext()) {
            context.setServletContext(new MockServletContext());
            context.getEnvironment().setActiveProfiles("jwt-auth");
            context.getEnvironment().getPropertySources().addFirst(new MapPropertySource(
                    "test", Map.of("app.cors.allowed-origin", "http://localhost:3000")));
            context.register(Config.class);
            context.refresh();
            MockMvc mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
            var admin = user("admin").authorities(new SimpleGrantedAuthority("ROLE_ADMIN"),
                    new SimpleGrantedAuthority("DASHBOARD_VIEW"), new SimpleGrantedAuthority("INVENTORY_VIEW"),
                    new SimpleGrantedAuthority("ORDER_RETURN_APPROVE"));

            for (String path : List.of("customers", "user", "staff", "dashboard", "order", "inventory", "campaigns", "product")) {
                mvc.perform(get("/api/v1/" + path).with(admin)).andExpect(status().isOk());
            }
            mvc.perform(post("/api/v1/order-return/1/approve").with(admin).with(csrf()))
                    .andExpect(status().isOk());
            mvc.perform(get("/api/v1/cart").with(admin)).andExpect(status().isForbidden());
            for (String role : List.of("ADMIN", "SALES", "CUSTOMER_SUPPORT", "MARKETING", "USER")) {
                mvc.perform(post("/api/v1/inventory/adjustments").with(user("tester").roles(role))
                        .with(csrf()).contentType("application/json").content(VALID_ADJUSTMENT))
                        .andExpect(status().isForbidden());
            }
            var adjustment = new InventoryAdjustmentRequest("Kiểm kê",
                    List.of(new InventoryAdjustmentRequest.Item(1L, 5, 6)));
            for (String role : List.of("WAREHOUSE", "ADMIN")) {
                var actor = new CurrentUser(42L, "tester@example.test", "tester", List.of(role));
                var session = UsernamePasswordAuthenticationToken.authenticated(actor, null,
                        List.of(new SimpleGrantedAuthority("ROLE_" + role), new SimpleGrantedAuthority("INVENTORY_ADJUST")));
                mvc.perform(post("/api/v1/inventory/adjustments").with(authentication(session)).with(csrf())
                        .contentType("application/json")
                        .content(VALID_ADJUSTMENT)).andExpect(status().isOk());
            }
            verify(context.getBean(InventoryService.class), times(2)).adjust(adjustment, 42L);
            mvc.perform(get("/api/v1/order").with(user("sales").roles("SALES"))).andExpect(status().isOk());
            mvc.perform(get("/api/v1/inventory").with(user("warehouse").authorities(new SimpleGrantedAuthority("INVENTORY_VIEW")))).andExpect(status().isOk());
            mvc.perform(get("/api/v1/dashboard").with(user("sales").roles("SALES"))).andExpect(status().isForbidden());
            var employee = user("staff").roles("SALES");
            mvc.perform(get("/api/v1/cart").with(employee)).andExpect(status().isForbidden());
            mvc.perform(get("/api/v1/cart")).andExpect(status().isUnauthorized());
            var customer = new CurrentUser(12L, "customer@example.test", "customer", List.of("USER"),
                    "USER", Map.of("USER", java.util.Set.of("STOREFRONT_CART_VIEW")));
            var customerAuth = UsernamePasswordAuthenticationToken.authenticated(customer, null, customer.authorities());
            mvc.perform(get("/api/v1/cart").with(authentication(customerAuth))).andExpect(status().isOk());
            mvc.perform(post("/api/v1/cart/quote").with(csrf())
                    .contentType("application/json").content("{\"items\":[]}")).andExpect(status().isOk());
            mvc.perform(post("/api/v1/cart/quote").with(employee).with(csrf())
                    .contentType("application/json").content("{\"items\":[]}")).andExpect(status().isForbidden());
            mvc.perform(post("/api/v1/cart/quote").with(authentication(customerAuth)).with(csrf())
                    .contentType("application/json").content("{\"items\":[]}")).andExpect(status().isForbidden());
            mvc.perform(post("/api/v1/cart/quote").with(user("quote-only")
                    .authorities(new SimpleGrantedAuthority("STOREFRONT_CART_QUOTE"))).with(csrf())
                    .contentType("application/json").content("{\"items\":[]}")).andExpect(status().isOk());
            verify(context.getBean(CartService.class)).get(12L);
            mvc.perform(get("/api/v1/product")).andExpect(status().isOk());
            mvc.perform(post("/api/v1/inventory/adjustments").with(user("viewer")
                    .authorities(new SimpleGrantedAuthority("INVENTORY_VIEW"))).with(csrf())
                    .contentType("application/json").content(VALID_ADJUSTMENT))
                    .andExpect(status().isForbidden());
        }
    }
}
