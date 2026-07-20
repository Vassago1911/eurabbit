# ==========================================
# STAGE 1: Frontend (Elm) Build & Embed Preparation
# ==========================================
FROM node:20-slim AS frontend-builder
WORKDIR /app

# JETZT NEU: CA-Certificates installieren, damit SSL-Handshakes klappen
RUN apt-get update && apt-get install -y ca-certificates && rm -rf /var/lib/apt/lists/*

# Elm global installieren
# Elm wieder völlig normal und unfallfrei installieren
RUN npm install -g elm --unsafe-perm

# Elm-Projekt sauber initialisieren
RUN mkdir -p src && printf 'y\n' | elm init
RUN yes y | elm install elm/http && yes y | elm install elm/time && yes y | elm install elm/json

# Elm-Projekt sauber initialisieren (ohne interaktiven Prompt)
RUN mkdir -p src

# Reinen, unbestechlichen Elm-Code schreiben (Inlined styles für absolute Langlebigkeit)
RUN echo 'module Main exposing (..)\n\
\n\
import Browser\n\
import Html exposing (..)\n\
import Html.Attributes exposing (..)\n\
import Html.Events exposing (onClick, onInput)\n\
import Http\n\
import Json.Decode as Decode exposing (Decoder, field, string, list)\n\
import Json.Encode as Encode\n\
\n\
type alias Post = \n\
    { id : String, title : String, body : String, created_at : String }\n\
\n\
type alias Model =\n\
    { posts : List Post\n\
    , inputTitle : String\n\
    , inputBody : String\n\
    , status : String\n\
    }\n\
\n\
type Msg\n\
    = GotPosts (Result Http.Error (List Post))\n\
    | SetTitle String\n\
    | SetBody String\n\
    | SubmitPost\n\
    | PostSaved (Result Http.Error Post)\n\
    | Refresh\n\
\n\
init : () -> ( Model, Cmd Msg )\n\
init _ =\n\
    ( { posts = [], inputTitle = "", inputBody = "", status = "Aktiv" }\n\
    , fetchPosts\n\
    )\n\
\n\
fetchPosts : Cmd Msg\n\
fetchPosts =\n\
    Http.get\n\
        { url = "/api/posts"\n\
        , expect = Http.expectJson GotPosts (Decode.list postDecoder)\n\
        }\n\
\n\
postDecoder : Decoder Post\n\
postDecoder =\n\
    Decode.map4 Post\n\
        (field "id" string)\n\
        (field "title" string)\n\
        (field "body" string)\n\
        (field "created_at" string)\n\
\n\
savePost : String -> String -> Cmd Msg\n\
savePost title body =\n\
    Http.post\n\
        { url = "/api/posts"\n\
        , body = Http.jsonBody (Encode.object [ ("title", Encode.string title), ("body", Encode.string body) ])\n\
        , expect = Http.expectJson PostSaved postDecoder\n\
        }\n\
\n\
update : Msg -> Model -> ( Model, Cmd Msg )\n\
update msg model =\n\
    case msg of\n\
        GotPosts result ->\n\
            case result of\n\
                Ok loadedPosts -> ( { model | posts = loadedPosts, status = "Aktiv" }, Cmd.none )\n\
                Err _ -> ( { model | status = "Fehler beim Laden" }, Cmd.none )\n\
        SetTitle t -> ( { model | inputTitle = t }, Cmd.none )\n\
        SetBody b -> ( { model | inputBody = b }, Cmd.none )\n\
        SubmitPost ->\n\
            if model.inputTitle /= "" && model.inputBody /= "" then\n\
                ( { model | status = "Sende Impuls..." }, savePost model.inputTitle model.inputBody )\n\
            else\n\
                ( model, Cmd.none )\n\
        PostSaved result ->\n\
            case result of\n\
                Ok _ -> ( { model | inputTitle = "", inputBody = "", status = "Erfolgreich gepostet" }, fetchPosts )\n\
                Err _ -> ( { model | status = "Fehler beim Speichern" }, Cmd.none )\n\
        Refresh -> ( model, fetchPosts )\n\
\n\
view : Model -> Html Msg\n\
view model =\n\
    div [ style "max-width" "56rem", style "margin" "0 auto", style "padding" "1.5rem" ]\n\
        [ header [ style "display" "flex", style "justify-content" "space-between", style "align-items" "center", style "margin-bottom" "2rem", style "border-bottom" "1px solid #1f2937", style "padding-bottom" "1rem" ]\n\
            [ h1 [ style "font-size" "1.875rem", style "font-weight" "800", style "color" "#34d399", style "margin" "0" ] \n\
                [ text "🐇 EuRaBbiT ", span [ style "font-size" "0.75rem", style "font-family" "monospace", style "color" "#6b7280" ] [ text "v0.1.0-AGPL" ] ]\n\
            , div [ style "font-size" "0.75rem", style "background-color" "#1f2937", style "padding" "0.25rem 0.75rem", style "border-radius" "0.25rem", style "color" "#9ca3af", style "font-family" "monospace" ] [ text "Manifest Operational Tool" ]\n\
            ]\n\
        , main_ [ style "display" "grid", style "grid-template-columns" "2fr 1fr", style "gap" "1.5rem" ]\n\
            [ section []\n\
                [ h2 [ style "font-size" "1.25rem", style "font-weight" "700", style "margin-bottom" "1rem", style "color" "#d1d5db" ] [ text "Asynchroner Workspace (Top 100)" ]\n\
                , div [ style "display" "flex", style "flex-direction" "column", style "gap" "1rem" ] (List.map renderPost model.posts)\n\
                ]\n\
            , section [ style "background-color" "#1f2937", style "padding" "1rem", style "border-radius" "0.75rem", style "border" "1px solid #374151", style "height" "fit-content" ]\n\
                [ h2 [ style "font-size" "1.125rem", style "font-weight" "700", style "margin-bottom" "1rem", style "color" "#34d399", style "margin-top" "0" ] [ text "Neuer Impuls" ]\n\
                , div [ style "display" "flex", style "flex-direction" "column", style "gap" "0.75rem" ]\n\
                    [ input [ placeholder "Titel", value model.inputTitle, onInput SetTitle, style "width" "100%", style "background-color" "#111827", style "border" "1px solid #374151", style "border-radius" "0.25rem", style "padding" "0.5rem", style "color" "#f3f4f6" ] []\n\
                    , textarea [ placeholder "Manifest-Inhalt oder Arbeitsergebnis...", value model.inputBody, onInput SetBody, rows 4, style "width" "100%", style "background-color" "#111827", style "border" "1px solid #374151", style "border-radius" "0.25rem", style "padding" "0.5rem", style "color" "#f3f4f6", style "resize" "vertical" ] []\n\
                    , button [ onClick SubmitPost, style "width" "100%", style "background-color" "#059669", style "color" "white", style "font-weight" "700", style "padding" "0.5rem", style "border-radius" "0.25rem", style "border" "none", style "cursor" "pointer" ] [ text "Posten" ]\n\
                    ]\n\
                , div [ style "margin-top" "1.5rem", style "padding-top" "1rem", style "border-top" "1px solid #374151", style "font-size" "0.65rem", style "color" "#9ca3af", style "line-height" "1.5" ]\n\
                    [ p [] [ text ("⚡ **Autarkie-Modus:** " ++ model.status) ]\n\
                    , p [] [ text "💾 **Speicher:** /app/data/eurabbit.db" ]\n\
                    , p [ style "font-style" "italic", style "margin-top" "0.5rem" ] [ text "📣 Wer das Megafon will, muss nackt tanzen." ]\n\
                    ]\n\
                ]\n\
            ]\n\
        ]\n\
\n\
renderPost : Post -> Html Msg\n\
renderPost post =\n\
    article [ style "background-color" "#1f2937", style "padding" "1rem", style "border-radius" "0.75rem", style "border" "1px solid #374151", style "box-shadow" "0 4px 6px -1px rgba(0,0,0,0.1)" ]\n\
        [ div [ style "display" "flex", style "justify-content" "space-between", style "align-items" "flex-start", style "margin-bottom" "0.5rem" ]\n\
            [ h3 [ style "font-size" "1rem", style "font-weight" "700", style "color" "#6ee7b7", style "margin" "0" ] [ text post.title ]\n\
            , span [ style "font-size" "0.65rem", style "font-family" "monospace", style "color" "#6b7280" ] [ text post.created_at ]\n\
            ]\n\
        , p [ style "font-size" "0.875rem", style "color" "#d1d5db", style "white-space" "pre-line", style "margin" "0" ] [ text post.body ]\n\
        ]\n\
\n\
main : Program () Model Msg\n\
main =\n\
    Browser.element { init = init, update = update, view = view, subscriptions = \\_ -> Sub.none }\n\
' > src/Main.elm

# JETZT DER TRICK: Wir löschen eventuelle Reste und kompilieren ohne Optimierungs-Konflikt
RUN rm -rf elm-stuff && elm make src/Main.elm --output=elm.js

# Monolithisches HTML-Template erzeugen, das den Javascript-Code nativ umschließt
RUN echo '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Eurabbit OS</title><style>html,body{background-color:#111827;color:#f3f4f6;font-family:ui-sans-serif,system-ui,-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;margin:0;padding:0;}</style></head><body><div id="elm-app"></div><script>' > index.html
RUN cat elm.js >> index.html
RUN echo '</script><script>Elm.Main.init({node:document.getElementById("elm-app")});</script></body></html>' >> index.html


# ==========================================
# STAGE 2: Backend (Rust + SQLite) bauen
# ==========================================
# JETZT NEU: Upgrade auf eine moderne Rust-Version (z.B. 1.85-slim)
FROM rust:1.85-slim AS builder
WORKDIR /app

RUN apt-get update && apt-get install -y libsqlite3-dev pkg-config && rm -rf /var/lib/apt/lists/*
RUN cargo new --bin eurabbit
WORKDIR /app/eurabbit

RUN echo ' \n\
[package] \n\
name = "eurabbit" \n\
version = "0.1.0" \n\
edition = "2024" \n\
[dependencies] \n\
axum = "0.7" \n\
tokio = { version = "1", features = ["full"] } \n\
serde = { version = "1", features = ["derive"] } \n\
serde_json = "1" \n\
rusqlite = { version = "0.31", features = ["bundled"] } \n\
chrono = { version = "0.4", features = ["serde"] } \n\
uuid = { version = "1", features = ["v4", "serde"] } \n\
' > Cargo.toml

COPY --from=frontend-builder /app/index.html src/frontend.html
# Unzerstörbares Einzeilen-Printf, das garantiert eine valide main.rs erzeugt
RUN printf 'use axum::{routing::{get, post}, Router, Json, extract::State};\nuse std::net::SocketAddr;\nuse std::sync::{Arc, Mutex};\nuse rusqlite::Connection;\nuse serde::{Serialize, Deserialize};\nuse chrono::Utc;\nuse uuid::Uuid;\n\n#[derive(Serialize, Deserialize, Clone)]\nstruct Post { id: String, title: String, body: String, created_at: String }\n#[derive(Deserialize)]\nstruct CreatePost { title: String, body: String }\nstruct AppState { db: Mutex<Connection> }\n\n#[tokio::main]\nasync fn main() {\n    std::fs::create_dir_all("/app/data").unwrap();\n    let conn = Connection::open("/app/data/eurabbit.db").unwrap();\n    conn.execute("CREATE TABLE IF NOT EXISTS posts (id TEXT PRIMARY KEY, title TEXT, body TEXT, created_at TEXT)", []).unwrap();\n    let shared_state = Arc::new(AppState { db: Mutex::new(conn) });\n    let app = Router::new().route("/", get(serve_frontend)).route("/api/posts", get(get_posts).post(create_post)).with_state(shared_state);\n    let addr = SocketAddr::from(([0, 0, 0, 0], 161));\n    let listener = tokio::net::TcpListener::bind(addr).await.unwrap();\n    axum::serve(listener, app).await.unwrap();\n}\n\nasync fn serve_frontend() -> axum::response::Html<&'"'"'static str> {\n    axum::response::Html(include_str!("frontend.html"))\n}\n\nasync fn get_posts(State(state): State<Arc<AppState>>) -> Json<Vec<Post>> {\n    let db = state.db.lock().unwrap();\n    let mut stmt = db.prepare("SELECT id, title, body, created_at FROM posts ORDER BY rowid DESC LIMIT 100").unwrap();\n    let post_iter = stmt.query_map([], |row| {\n        Ok(Post { id: row.get(0)?, title: row.get(1)?, body: row.get(2)?, created_at: row.get(3)? })\n    }).unwrap();\n    Json(post_iter.map(|p| p.unwrap()).collect())\n}\n\nasync fn create_post(State(state): State<Arc<AppState>>, Json(payload): Json<CreatePost>) -> Json<Post> {\n    let db = state.db.lock().unwrap();\n    let new_post = Post {\n        id: Uuid::new_v4().to_string(),\n        title: payload.title,\n        body: payload.body,\n        created_at: Utc::now().to_rfc3339(),\n    };\n    db.execute("INSERT INTO posts (id, title, body, created_at) VALUES (?1, ?2, ?3, ?4)", [&new_post.id, &new_post.title, &new_post.body, &new_post.created_at]).unwrap();\n    Json(new_post)\n}\n' > src/main.rs

RUN cargo build --release

# ==========================================
# STAGE 3: Minimal Runtime Image
# ==========================================
FROM debian:bookworm-slim
WORKDIR /app
RUN apt-get update && apt-get install -y libsqlite3-0 && rm -rf /var/lib/apt/lists/*
COPY --from=builder /app/eurabbit/target/release/eurabbit /app/eurabbit

EXPOSE 161
CMD ["/app/eurabbit"]
