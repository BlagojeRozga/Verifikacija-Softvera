package rs.matf.prodavnica;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

// Test kontrolera bez pravog servera: MockMvc "glumi" HTTP zahteve.
@WebMvcTest(ProizvodController.class)
class ProizvodControllerTest {

    @Autowired
    private MockMvc mvc;

    @Test
    void vracaPostojeciProizvod() throws Exception {
        mvc.perform(get("/api/proizvodi/1"))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.naziv").value("Tastatura"));
    }

    @Test
    void nepostojeciProizvodDaje404() throws Exception {
        mvc.perform(get("/api/proizvodi/999"))
           .andExpect(status().isNotFound());
    }

    @Test
    void negativnaCenaJeOdbijena() throws Exception {
        mvc.perform(post("/api/proizvodi")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"naziv\":\"Monitor\",\"cena\":-1}"))
           .andExpect(status().isBadRequest());
    }
}
