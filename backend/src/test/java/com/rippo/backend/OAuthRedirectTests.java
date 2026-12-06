package com.rippo.backend;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.util.UriComponentsBuilder;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
class OAuthRedirectTests {

    @LocalServerPort
    private int port;

    @Test
    void githubCallbackUsesPublicHttpsOriginBehindProxy() throws Exception {
        HttpRequest request = HttpRequest.newBuilder(
                        URI.create("http://localhost:" + port + "/oauth2/authorization/github"))
                .header("X-Forwarded-Proto", "https")
                .header("X-Forwarded-Host", "rippo.example")
                .header("X-Forwarded-Port", "443")
                .GET().build();

        HttpResponse<Void> response = HttpClient.newHttpClient()
                .send(request, HttpResponse.BodyHandlers.discarding());

        assertThat(response.statusCode()).isEqualTo(302);
        URI location = URI.create(response.headers().firstValue("location").orElseThrow());
        assertThat(location.getHost()).isEqualTo("github.com");
        assertThat(UriComponentsBuilder.fromUriString("?" + location.getQuery())
                .build().getQueryParams().getFirst("redirect_uri"))
                .isEqualTo("https://rippo.example/login/oauth2/code/github");
    }
}
