/*
 * Copyright Strimzi authors.
 * License: Apache License 2.0 (see the file LICENSE or http://apache.org/licenses/LICENSE-2.0.html).
 */
package io.strimzi.mcp.metrics.prometheus.service;

import io.strimzi.mcp.metrics.prometheus.config.PrometheusConfig;
import jakarta.ws.rs.client.ClientRequestContext;
import jakarta.ws.rs.core.MultivaluedHashMap;
import jakarta.ws.rs.core.MultivaluedMap;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.Mockito.when;

/**
 * Unit tests for {@link PrometheusAuthFilter}.
 * Core authentication logic is tested in
 * {@link io.strimzi.mcp.common.auth.AbstractAuthFilterTest}.
 */
class PrometheusAuthFilterTest {

    @Mock
    private ClientRequestContext requestContext;

    @Mock
    private PrometheusConfig config;

    private MultivaluedMap<String, Object> headers;
    private PrometheusAuthFilter filter;

    @TempDir
    Path tempDir;

    PrometheusAuthFilterTest() {
    }

    @BeforeEach
    void setUp() throws ReflectiveOperationException {
        MockitoAnnotations.openMocks(this);
        headers = new MultivaluedHashMap<>();
        when(requestContext.getHeaders()).thenReturn(headers);

        filter = new PrometheusAuthFilter();
        java.lang.reflect.Field configField = PrometheusAuthFilter.class.getDeclaredField("config");
        configField.setAccessible(true);
        configField.set(filter, config);
    }

    @Test
    void noAuthModeDoesNotAddHeaders() throws IOException {
        when(config.authMode()).thenReturn("none");

        filter.filter(requestContext);

        assertNull(headers.getFirst("Authorization"));
    }

    @Test
    void basicAuthModeDoesNotAddHeaders() throws IOException {
        when(config.authMode()).thenReturn("basic");

        filter.filter(requestContext);

        assertNull(headers.getFirst("Authorization"));
    }

    @Test
    void bearerTokenModeAddsAuthorizationHeader() throws IOException {
        when(config.authMode()).thenReturn("bearer-token");
        when(config.bearerToken()).thenReturn(Optional.of("test-token-123"));

        filter.filter(requestContext);

        assertEquals("Bearer test-token-123", headers.getFirst("Authorization"));
    }

    @Test
    void bearerTokenModeTrimsToken() throws IOException {
        when(config.authMode()).thenReturn("bearer-token");
        when(config.bearerToken()).thenReturn(Optional.of("  test-token-456  "));

        filter.filter(requestContext);

        assertEquals("Bearer test-token-456", headers.getFirst("Authorization"));
    }

    @Test
    void bearerTokenModeWithoutTokenDoesNotAddHeader() throws IOException {
        when(config.authMode()).thenReturn("bearer-token");
        when(config.bearerToken()).thenReturn(Optional.empty());

        filter.filter(requestContext);

        assertNull(headers.getFirst("Authorization"));
    }

    @Test
    void bearerTokenModeWithBlankTokenDoesNotAddHeader() throws IOException {
        when(config.authMode()).thenReturn("bearer-token");
        when(config.bearerToken()).thenReturn(Optional.of("   "));

        filter.filter(requestContext);

        assertNull(headers.getFirst("Authorization"));
    }

    @Test
    void serviceAccountTokenModeReadsTokenFromFile() throws IOException {
        Path tokenFile = tempDir.resolve("token");
        Files.writeString(tokenFile, "sa-token-content");

        when(config.authMode()).thenReturn("sa-token");
        when(config.saTokenPath()).thenReturn(tokenFile.toString());

        filter.filter(requestContext);

        assertEquals("Bearer sa-token-content", headers.getFirst("Authorization"));
    }

    @Test
    void serviceAccountTokenModeTrimsTokenFromFile() throws IOException {
        Path tokenFile = tempDir.resolve("token");
        Files.writeString(tokenFile, "  sa-token-with-whitespace  \n");

        when(config.authMode()).thenReturn("sa-token");
        when(config.saTokenPath()).thenReturn(tokenFile.toString());

        filter.filter(requestContext);

        assertEquals("Bearer sa-token-with-whitespace", headers.getFirst("Authorization"));
    }

    @Test
    void serviceAccountTokenModeWithMissingFileDoesNotAddHeader() throws IOException {
        when(config.authMode()).thenReturn("sa-token");
        when(config.saTokenPath()).thenReturn("/nonexistent/token");

        filter.filter(requestContext);

        assertNull(headers.getFirst("Authorization"));
    }

    @Test
    void unknownAuthModeDoesNotAddHeader() throws IOException {
        when(config.authMode()).thenReturn("unknown-mode");

        filter.filter(requestContext);

        assertNull(headers.getFirst("Authorization"));
    }

    @Test
    void authModeIsCaseInsensitive() throws IOException {
        when(config.authMode()).thenReturn("BEARER-TOKEN");
        when(config.bearerToken()).thenReturn(Optional.of("test-token"));

        filter.filter(requestContext);

        assertEquals("Bearer test-token", headers.getFirst("Authorization"));
    }
}
