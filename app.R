# =============================================================================
# Visualizador de Fragmentación social. 
# =============================================================================

library(shiny)
library(bslib)
library(plotly)    # gráficos interactivos (zoom y datos al pasar el mouse)
library(DT)        # tablas interactivas (buscar, ordenar, paginar)
library(leaflet)   # mapas interactivos (nuevo)
library(tidyverse)
library(sf)        # los objetos de indicadores.rds son sf (columna geometry)
################################################################################
TITULO <- "Vizualizador de Fragmentación Social en Uruguay"

# COLORES
COLOR_PRINCIPAL  <- "#5A189A"   # cajas de números, barras, botón, links
COLOR_SECUNDARIO <- "#9D4EDD"   # barras de participación
COLOR_FONDO      <- "#FFFFFF"   # fondo de la página
COLOR_TEXTO      <- "#2E0A4E"   # color de las letras
COLOR_NAVEGACION <- "#2E0A4E"   # barra de navegación de arriba (nuevo)

# Tipografías. Cualquier nombre de https://fonts.google.com funciona, por ejemplo "Lato",
# "Roboto Slab", "Playfair Display", "Space Mono" o "Caveat".
FUENTE_TEXTO   <- "Inter"
FUENTE_TITULOS <- "Oswald"

### Codigo Estatico 
indicadores <- read_rds("data/processed/indicadores.rds")
dptos <- read_rds("data/processed/departamentos.rds")


filtros <- list(
  regiones      = dptos |> distinct(REGION) |> arrange(REGION) |> pull(REGION),
  departamentos = dptos |> arrange(NOMBDEPTO) |> pull(DPTO, name = NOMBDEPTO),
  niveles       = indicadores |> names() |> as_factor() |> fct_rev() |> levels(),
  indicadores   = c(
    "Índice de Fragmentación Social" = "IFS",
    "Adultos sin pareja (%)"         = "p_estado_civil",
    "Hogares unipersonales (%)"      = "p_unipersonal",
    "Hogares no propietarios (%)"    = "p_no_propietarios",
    "Migrantes recientes (%)"        = "p_migrantes"
  )
)

# BOTONES: valores iniciales de los filtros, para "Restablecer"
por_defecto <- list(
  indicador    = "IFS",
  region       = filtros$regiones,
  departamento = character(0),        # vacío = todos
  nivel        = "Departamento"
)

################################################################################
# FUNCIONES

source("functions.R", local = TRUE)
################################################################################
# INTERFAZ (UI)

ui <- page_sidebar(
  title = TITULO,

  # SIDEBAR
  sidebar = sidebar(
    title = "Filtros",
    width = 350,   

    # Componentes del IFS (columnas p_*) en gris e indentados en el menú de indicador
    tags$style(HTML('
      #indicador + .selectize-control .option[data-value^="p_"] {
        padding-left: 1.75rem;
        color: #6c757d;
      }
      /* Mapa sin mapa base: fondo blanco en lugar del gris por defecto de leaflet */
      #mapa.leaflet-container {
        background: #fff;
      }    ')),

    selectInput(
      inputId  = "indicador",
      label    = "Indicador:",
      choices  = filtros$indicadores,
      selected = "IFS"
    ),

    hr(),

    selectInput(
      inputId  = "region",
      label    = "Región:",
      choices  = filtros$regiones,
      selected = filtros$regiones,
      multiple = TRUE
    ),

    selectizeInput(
      inputId  = "departamento",
      label    = "Departamento:",
      choices  = filtros$departamentos,
      multiple = TRUE,
      options  = list(placeholder = "Todos")
    ),

    shinyWidgets::sliderTextInput(
      inputId  = "nivel",
      label    = "Nivel de agregación:",
      choices  = filtros$niveles,
      selected = "Departamento",
      grid     = TRUE,
      hide_min_max = TRUE   # arriba solo se muestra el nivel elegido
    ),

    # BOTONES

    actionButton("restablecer", "Restablecer filtros", class = "btn-outline-secondary w-100"),
    actionButton("aplicar", "Aplicar filtros", class = "btn-primary w-100"),

    p("Fuente: Censo 2023, INE", class = "mt-auto small text-muted")
  ),

  # MAPA
  card(
    full_screen = TRUE,
    leafletOutput("mapa")
  )
)


server <- function(input, output, session) {

  # DEPARTAMENTO DEPENDE DE FILTRO REGION. 
  observeEvent(input$region, ignoreNULL = FALSE, {
    opciones <- dptos |>
      filter(is.null(input$region) | REGION %in% input$region) |>
      arrange(NOMBDEPTO) |>
      pull(DPTO, name = NOMBDEPTO)

    updateSelectizeInput(
      session, "departamento",
      choices  = opciones,
      # conserva los departamentos ya elegidos que sigan siendo válidos
      selected = intersect(isolate(input$departamento), opciones)
    )
  })


  #BOTONES. 
  aplicados <- reactiveVal(por_defecto)

  # Aplicar ejecuta los filtros
  observeEvent(input$aplicar, {
    aplicados(list(
      indicador    = input$indicador,
      region       = input$region,
      departamento = input$departamento,
      nivel        = input$nivel
    ))
  })

  # Reestablecer vuelve a los valores por defecto. ReactiveVal hace que se actualice. 
  observeEvent(input$restablecer, {
    updateSelectInput(session, "indicador", selected = por_defecto$indicador)
    updateSelectInput(session, "region", selected = por_defecto$region)
    updateSelectizeInput(session, "departamento", selected = por_defecto$departamento)
    shinyWidgets::updateSliderTextInput(session, "nivel", selected = por_defecto$nivel)
    aplicados(por_defecto)
  })

  # Datos del mapa: nivel elegido + filtros ---------------------------------
  datos <- reactive({
    f <- aplicados()
    d <- indicadores[[f$nivel]]

    if ("DEPTO" %in% names(d)) {
      d <- d |>
        select(-any_of(c("REGION", "NOMBDEPTO"))) |>
        left_join(dptos |> select(DEPTO = DPTO, NOMBDEPTO, REGION), by = "DEPTO")
    }

    d <- d |> filter(length(f$region) == 0 | REGION %in% f$region)

    if (f$nivel != "Región") {
      d <- d |> filter(length(f$departamento) == 0 | DEPTO %in% f$departamento)
    }

    validate(need(nrow(d) > 0, "Ningún polígono cumple los filtros."))
    
    d |>
      mutate(
        nombre = switch(f$nivel,
          "Región"       = REGION,
          "Departamento" = NOMBDEPTO,
          "Sección"      = str_glue("{NOMBDEPTO} · Sección {SECC}"),
          "Segmento"     = str_glue("{NOMBDEPTO} · Secc. {SECC} · Seg. {SEG}")
        ),
        valor = .data[[f$indicador]]
      )
  })

  # Mapa ----------------------------------------------------------------------
  output$mapa <- renderLeaflet({
    d   <- datos()
    f   <- aplicados()
    ind <- f$indicador

    # La paleta se calcula con TODO el país en el nivel elegido (no solo con
    # los polígonos filtrados): un mismo valor tiene el mismo color con o sin filtros.
    pal <- paleta(indicadores[[f$nivel]][[ind]], es_indice = ind == "IFS")

    leaflet(d) |>
      addPolygons(
        fillColor   = ~pal(valor),
        fillOpacity = 1,
        color       = "white",   # borde fino entre polígonos
        weight      = 0.5,
        label       = etiquetas(d, indicador = ind),
        labelOptions = labelOptions(textsize = "12px", direction = "auto"),
        highlightOptions = highlightOptions(
          weight = 2, color = "#333", bringToFront = TRUE
        )
      )
  })

}

shinyApp(ui, server)