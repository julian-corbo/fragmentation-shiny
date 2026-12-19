# =============================================================================
# Visualizador de Fragmentación social.
# =============================================================================

library(shiny)
library(bslib)
library(plotly)    # gráficos interactivos (zoom y datos al pasar el mouse)
library(DT)        # tablas interactivas (buscar, ordenar, paginar)
library(leaflet)   # mapas interactivos (nuevo)
library(markdown)  
library(tidyverse)
library(sf)
################################################################################
TITULO <- "Visualizador de Fragmentación Social en Uruguay"

# COLORES
COLOR_PRINCIPAL  <- "#5A189A"   # cajas de números, barras, botón, links
COLOR_SECUNDARIO <- "#9D4EDD"   # barras de participación
COLOR_NAVBAR     <- "#5A189A"  # Color de la franja de titulo
COLOR_FONDO      <- "#FFFFFF"   # fondo de la página
COLOR_TEXTO      <- "#2E0A4E"   # color de las letras

# Tipografias 
FUENTE_TEXTO   <- "Manrope"
FUENTE_TITULOS <- "Nunito"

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
  departamento = character(0),
  nivel        = "Departamento",
  solo_visibles = FALSE
)

################################################################################
# FUNCIONES

source("R/functions.R", local = TRUE)

# bs_theme_preview()
app_theme <- bs_theme(
  version = 5, bg = COLOR_FONDO, fg = COLOR_TEXTO,
  primary = COLOR_PRINCIPAL, secondary = COLOR_SECUNDARIO,
  "navbar-bg" = COLOR_NAVBAR, "select-color-item" = "#E0CFF5", 
  "select-color-item-text" = COLOR_TEXTO,
  "select-color-item-text" = COLOR_TEXTO,
  "select-border-radius"   = "0.75rem",
  "card-border-radius"   = "0.75rem",
  "btn-border-radius"   = "0.75rem",
  "input-border-radius"   = "0.75rem",
  "modal-content-border-radius" = "0.75rem",
  "border-radius" = "0.75rem",               
  "bslib-sidebar-toggle-bg" = "#E0CFF5",     
  "card-border-color" = "#FFFFF",
  "bslib-sidebar-border" ="0px solid",
  base_font    = font_google(FUENTE_TEXTO,   local = FALSE),
  heading_font = font_google(FUENTE_TITULOS, local = FALSE)
) |>
  bs_add_rules("
    /* Ícono de tabla en el botón del ranking */
    /* La flecha se hace transparente, NO display: none: bslib espera que termine */
    /* de girar para volver a mostrar el contenido del sidebar */
    .bslib-sidebar-layout.sidebar-right > .collapse-toggle > .collapse-icon {
      position: absolute;
      opacity: 0 !important;
    }
    .bslib-sidebar-layout.sidebar-right > .collapse-toggle:before {
      content: '';
      width: 1rem;
      height: 1rem;
      background-color: currentColor;
      mask: url('data:image/svg+xml,%3Csvg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 16 16%22%3E%3Cpath d=%22M0 2a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H2a2 2 0 0 1-2-2zm15 2h-4v3h4zm0 4h-4v3h4zm0 4h-4v3h3a1 1 0 0 0 1-1zm-5 3v-3H6v3zm-5 0v-3H1v2a1 1 0 0 0 1 1zm-4-4h4V8H1zm0-4h4V4H1zm5-3v3h4V4zm4 4H6v3h4z%22/%3E%3C/svg%3E') center / contain no-repeat;
      transition: transform 0.15s ease;
    }
    .bslib-sidebar-layout.sidebar-right > .collapse-toggle:hover {
      background-color: transparent !important;   /* sin fondo lila */
    }
    .bslib-sidebar-layout.sidebar-right > .collapse-toggle:hover:before {
      transform: scale(1.3);   /* se agranda al pasar el mouse */
    }
    /* DESACTIVADA: línea para agrandar o achicar los sidebars
    .bslib-sidebar-resize-handle .resize-indicator {
      background-color: #9D4EDD !important;
      opacity: 1 !important;
    }
    */
  ")

################################################################################
# INTERFAZ (UI)

ui <- page_sidebar(
  title    = TITULO,
  theme = app_theme,

      # SIDEBAR
      sidebar = sidebar(
        title = NULL,
        width = 350,

        tags$style(HTML('
          #indicador + .selectize-control .option[data-value^="p_"] {
            padding-left: 1.75rem;
            color: #6c757d;
          }
          #mapa.leaflet-container {
            background: #fff;
          }
          #ranking thead td > div:first-child {
            position: relative;
          }
          #ranking .glyphicon-remove-circle {
            position: absolute;
            right: 8px;
            top: 50%;
            transform: translateY(-50%);
            cursor: pointer;
            color: #6c757d;
            font-size: 1.1rem;
            line-height: 1;
            z-index: 2;
          }
          #ranking .glyphicon-remove-circle:before {
            content: "\\00d7";
          }
        ')),

        selectInput(
          inputId  = "indicador",
          label    = "Indicador:",
          choices  = filtros$indicadores,
          selected = "IFS"
        ),

        div(
          style = "margin: -1rem 0;",   # acerca el interruptor al selector
          input_switch(
            id    = "solo_visibles",
            label = span("Calcular IFS sobre lo filtrado", class = "small text-muted"),
            value = por_defecto$solo_visibles
          )
        ),

        hr(style = "margin: -0.75rem 0;"),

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
          hide_min_max = TRUE
        ),

        # BOTONES

        actionButton("restablecer", "Restablecer filtros", class = "btn-outline-secondary w-100"),
        actionButton("aplicar", "Aplicar filtros", class = "btn-primary w-100"),

        p("Fuente: Censo 2023, INE", class = "mt-auto small text-muted"),

        div(
          class = "small",
          actionLink("ayuda", "Ayuda"), " · ",
          actionLink("metodologia", "¿Qué es el IFS?")
        ),
      ),

      layout_columns(
        col_widths  = 12,
        row_heights = c(2, 1),

        # MAPA, con el RANKING en un sidebar a la derecha (se arrastra el borde para cambiar el ancho)
        card(
          full_screen = TRUE,
          layout_sidebar(
            sidebar = sidebar(
              title    = NULL,
              position = "right",
              width    = 450,
              padding  = c("0rem", "0.5rem", "1.5rem", "3rem"), 
              DTOutput("ranking")
            ),
            leafletOutput("mapa")
          )
        ),

        # COMPONENTES DEL IFS
        card(
          full_screen = FALSE,
          card_header(textOutput("titulo_componentes", inline = TRUE)),
          plotlyOutput("componentes")
        )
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
      selected = intersect(isolate(input$departamento), opciones)
    )
  })

  #LINKS
  
  observeEvent(input$ayuda, {
    showModal(modalDialog(
      title = "¿Cómo usar la App?",
      includeMarkdown("text/ayuda.md"),
      easyClose = TRUE,
      size = "xl",
      footer = modalButton("Cerrar")
    ))
  })

  observeEvent(input$metodologia, {
    showModal(modalDialog(
      title = "¿Qué es el IFS?",
      withMathJax(includeMarkdown("text/IFS.md")),
      easyClose = TRUE,
      size = "xl",
      footer = modalButton("Cerrar")
    ))
  })

  #BOTONES.
  aplicados <- reactiveVal(por_defecto)

  # Aplicar ejecuta los filtros
  observeEvent(input$aplicar, {
    aplicados(list(
      indicador    = input$indicador,
      region       = input$region,
      departamento = input$departamento,
      nivel        = input$nivel,
      solo_visibles = input$solo_visibles
    ))
  })

  # Reestablecer vuelve a los valores por defecto. aplicados hace que se actualice, borra el poligono elegido aunque no hayan cambiado los filtros.
  observeEvent(input$restablecer, {
    updateSelectInput(session, "indicador", selected = por_defecto$indicador)
    updateSelectInput(session, "region", selected = por_defecto$region)
    updateSelectizeInput(session, "departamento", selected = por_defecto$departamento)
    shinyWidgets::updateSliderTextInput(session, "nivel", selected = por_defecto$nivel)
    update_switch("solo_visibles", value = por_defecto$solo_visibles)
    aplicados(por_defecto)
    seleccionado(NULL)
  })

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

    # Por defecto los z comparan con todo el país (vienen de IFS.R).
    # Con el switch activado se recalculan solo con las unidades filtradas.
    if (f$solo_visibles) {
      d <- d |>
        mutate(
          across(starts_with("p_"), \(x) scale(x)[, 1], .names = "{str_replace(.col, '^p_', 'z_')}"),
          IFS = z_estado_civil + z_migrantes + z_no_propietarios + z_unipersonal
        )

      validate(need(
        any(is.finite(d$IFS)),
        "Para calcular el IFS solo con las unidades filtradas se necesitan al menos dos. Ampliá los filtros o desactivá la opción."
      ))
    }

    d |>
      mutate(
        nombre = switch(f$nivel,
          "Región"       = REGION,
          "Departamento" = NOMBDEPTO,
          "Sección"      = str_glue("{NOMBDEPTO} · Sección {SECC}"),
          "Segmento"     = str_glue("{NOMBDEPTO} · Secc. {SECC} · Seg. {SEG}")
        ) |>
          as.character(),
        valor = .data[[f$indicador]]
      )
  })

  #  -----------------------------------------------------------
  # Selector
  seleccionado <- reactiveVal(NULL)

  observeEvent(aplicados(), seleccionado(NULL))

  observeEvent(input$mapa_shape_click, {
    seleccionado(input$mapa_shape_click$id)
  })

  tabla_ranking <- reactive({
    datos() |>
      st_drop_geometry() |>
      arrange(desc(valor)) |>
      mutate(
        Rank = row_number(),
        across(any_of(c("REGION", "NOMBDEPTO")), as_factor)
      ) |>
      select(
        Rank,
        any_of(c(
          "Región"          = "REGION",
          "Departamento"    = "NOMBDEPTO",
          "Sección"         = "SECC",
          "Segmento"        = "SEG"
        )),
        Valor = valor,
        Población = POB,
        nombre
      )
  })

  observeEvent(input$ranking_rows_selected, ignoreNULL = FALSE, {
    if (is.null(input$ranking_rows_selected)) {
      fila <- which(tabla_ranking()$nombre == seleccionado())
      if (length(fila) > 0) selectRows(proxy_tabla, fila)
    } else {
      seleccionado(tabla_ranking() |> slice(input$ranking_rows_selected) |> pull(nombre) |> unname())
    }
  })

  output$ranking <- renderDT({
    input$restablecer
    es_ifs  <- aplicados()$indicador == "IFS"
    oculta  <- which(names(tabla_ranking()) == "nombre") - 1

    tabla <- tabla_ranking() |>
      datatable(
        rownames  = FALSE,
        selection = "single",
        filter    = "top",
        class     = "compact stripe hover",
        options   = list(
          dom        = "tip",
          pageLength = 15,
          scrollX    = TRUE,
          columnDefs = list(list(visible = FALSE, targets = oculta)),
          language   = list(
            info     = "_START_–_END_ de _TOTAL_",
            infoFiltered = "(de _MAX_)",
            zeroRecords  = "Sin resultados",
            paginate = list(previous = "‹", `next` = "›")
          )
        )
      ) |>
      formatRound("Población", digits = 0, mark = ".")

    if (es_ifs) {
      tabla |> formatRound("Valor", digits = 2, dec.mark = ",")
    } else {
      tabla |> formatPercentage("Valor", digits = 1, dec.mark = ",")
    }
  })

  observeEvent(seleccionado(), ignoreNULL = FALSE, {
    proxy <- leafletProxy("mapa") |> clearGroup("seleccion")
    req(seleccionado())

    proxy |>
      addPolylines(
        data    = datos() |> filter(nombre == seleccionado()),
        color   = "#000",
        weight  = 3,
        group   = "seleccion",
        options = pathOptions(interactive = FALSE)
      )
  })

  proxy_tabla <- dataTableProxy("ranking")

  observeEvent(seleccionado(), ignoreNULL = FALSE, {
    fila <- which(tabla_ranking()$nombre == seleccionado())

    if (length(fila) == 0) {
      selectRows(proxy_tabla, NULL)
    } else if (!isTRUE(input$ranking_rows_selected == fila)) {
      selectRows(proxy_tabla, fila)
      selectPage(proxy_tabla, ceiling(fila / 15))
    }
  })

  output$titulo_componentes <- renderText({
    if (is.null(seleccionado())) {
      "Componentes del IFS"
    } else {
      fila <- datos() |> st_drop_geometry() |> filter(nombre == seleccionado())
      str_glue("Componentes del IFS · {seleccionado()} (IFS = {scales::number(fila$IFS, accuracy = 0.01, decimal.mark = \",\")})")
    }
  })

  output$componentes <- renderPlotly({
    validate(need(
      seleccionado(),
      "Hacé clic en un polígono del mapa o en una fila del ranking para ver qué componentes explican su IFS."
    ))

    componentes <- filtros$indicadores[-1]
    nivel       <- aplicados()$nivel
    plural      <- c("Región" = "las regiones", "Departamento" = "los departamentos",
                     "Sección" = "las secciones", "Segmento" = "los segmentos")[[nivel]]

    # El promedio sale del mismo grupo con el que se calculó el IFS
    solo_visibles <- aplicados()$solo_visibles
    if (solo_visibles) plural <- str_c(plural, " filtrad", if (str_starts(plural, "las")) "as" else "os")

    promedios <- (if (solo_visibles) datos() else indicadores[[nivel]]) |>
      st_drop_geometry() |>
      summarise(across(starts_with("p_"), \(x) mean(x, na.rm = TRUE))) |>
      pivot_longer(everything(), names_to = "componente", names_prefix = "p_",
                   values_to = "promedio")

    datos() |>
      st_drop_geometry() |>
      filter(nombre == seleccionado()) |>
      select(starts_with("p_"), starts_with("z_")) |>
      pivot_longer(everything(), names_to = c(".value", "componente"),
                   names_pattern = "^(p|z)_(.*)") |>
      left_join(promedios, by = "componente") |>
      mutate(
        etiqueta = names(componentes)[match(str_c("p_", componente), componentes)],
        etiqueta = fct_reorder(etiqueta, z),
        color    = if_else(z >= 0, "#ec4647", "#257de0"),
        texto    = scales::number(z, accuracy = 0.01, decimal.mark = ","),
        tooltip  = str_glue(
          "<b>{etiqueta}</b><br>",
          "Valor: {scales::percent(p, accuracy = 0.1, decimal.mark = \",\")}<br>",
          "Promedio de {plural}: {scales::percent(promedio, accuracy = 0.1, decimal.mark = \",\")}<br>",
          "Aporte al IFS: {texto}"
        )
      ) |>
      plot_ly(
        x = ~z, y = ~etiqueta, type = "bar", orientation = "h",
        marker = list(color = ~color),
        text = ~str_c("<b>", texto, "</b>"), textposition = "outside",
        textfont = list(color = ~color),
        hovertext = ~tooltip,
        hovertemplate = "%{hovertext}<extra></extra>"
      ) |>
      layout(
        xaxis = list(
          title          = "Aporte al IFS (desvíos respecto al promedio)",
          showticklabels = FALSE,   # sin números en el eje
          showgrid       = FALSE,   # sin grilla
          zeroline       = TRUE     # línea del 0, el promedio
        ),
        yaxis = list(title = "", showgrid = FALSE),
        paper_bgcolor = "transparent",
        plot_bgcolor  = "transparent",
        margin = list(l = 10, r = 40)
      ) |>
      config(displayModeBar = FALSE)
  })

  output$mapa <- renderLeaflet({
    d   <- datos()
    f   <- aplicados()
    ind <- f$indicador

    # Los colores se cortan con el mismo grupo con el que se calculó el IFS
    base <- if (f$solo_visibles && ind == "IFS") d else indicadores[[f$nivel]]
    pal  <- paleta(base[[ind]], es_indice = ind == "IFS")

    leaflet(d) |>
      addPolygons(
        layerId     = ~as.character(nombre),
        fillColor   = ~pal(valor),
        fillOpacity = 1,
        color       = "white",
        weight      = 0.5,
        label       = etiquetas(d, indicador = ind),
        labelOptions = labelOptions(textsize = "12px", direction = "auto"),
        highlightOptions = highlightOptions(
          weight = 2, color = "#333", bringToFront = TRUE
        )
      ) |>
      leyenda(
        pal       = pal,
        es_indice = ind == "IFS",
        titulo    = names(filtros$indicadores)[filtros$indicadores == ind]
      )
  })

}

################################################################################
# ARRANCAR LA APP
shinyApp(ui, server)