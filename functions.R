# FUNCIONES DEL MAPA -- HECHO CON CLAUDE OPUS 5.5

# Paleta de color saturada en percentiles.
# Devuelve una función que recibe valores y devuelve colores.
#   - IFS (es_indice = TRUE): azul (bajo) - gris (0, el promedio) - rojo (alto)
#   - Componentes (proporciones): lila claro (bajo) - COLOR_PRINCIPAL (alto).
#     Un solo tono, sin connotación de bueno/malo: solo indica "menos" o "más".
# Los límites son los percentiles `saturacion` y 1 - `saturacion`: los valores
# más extremos quedan con el color pleno y el resto gana contraste.
#   saturacion = 0    -> del mínimo al máximo (más apagado)
#   saturacion = 0.05 -> percentiles 5 y 95
#   saturacion = 0.10 -> percentiles 10 y 90 (más fuerte)

paleta <- function(x, es_indice, saturacion = 0.05) {
  rango <- quantile(x, c(saturacion, 1 - saturacion), na.rm = TRUE, names = FALSE)
  if (anyNA(rango)) rango <- c(0, 1)                     # todo sin dato
  if (diff(rango) == 0) rango <- range(c(rango, 0))      # un solo valor: se compara con 0
  if (diff(rango) == 0) rango <- c(0, 1)                 # todo vale 0

  degrade <- if (!es_indice) {
    scales::gradient_n_pal(c("#f3eefa", COLOR_PRINCIPAL))
  } else {
    pos0 <- scales::rescale(0, from = rango)   # posición del 0 dentro del rango
    if (pos0 <= 0) {
      scales::gradient_n_pal(c("#efefef", "#ec4647"))              # todos positivos
    } else if (pos0 >= 1) {
      scales::gradient_n_pal(c("#257de0", "#efefef"))              # todos negativos
    } else {
      scales::gradient_n_pal(c("#257de0", "#efefef", "#ec4647"), values = c(0, pos0, 1))
    }
  }

  pal <- colorNumeric(palette = degrade, domain = rango, na.color = "#d9d9d9")

  # Recorta al rango antes de colorear (el tooltip sigue mostrando el valor real).
  # El rango queda guardado como atributo para armar la leyenda.
  f <- \(v) pal(pmin(pmax(v, rango[1]), rango[2]))
  attr(f, "rango") <- rango
  f
}

# Leyenda del mapa: 5 cortes entre los percentiles de la paleta.
# Los extremos llevan ≤ y ≥ porque la paleta satura más allá de esos valores.
leyenda <- function(mapa, pal, es_indice, titulo) {
  cortes <- attr(pal, "rango") |> (\(r) seq(r[1], r[2], length.out = 5))()

  etiquetas_ley <- if (es_indice) {
    scales::number(cortes, accuracy = 0.01, decimal.mark = ",")     # IFS: 2 decimales
  } else {
    scales::percent(cortes, accuracy = 0.1, decimal.mark = ",")     # componentes: %
  }

  etiquetas_ley <- etiquetas_ley |>
    (\(x) c(str_c("≤ ", x[1]), x[2:4], str_c("≥ ", x[5])))()

  mapa |>
    addLegend(
      position = "bottomright",
      colors   = pal(cortes) |> rev(),
      labels   = etiquetas_ley |> rev(),   # el valor más alto arriba
      title    = titulo,
      opacity  = 1
    )
}

# Tooltip de cada polígono.
#   - indicador: columna elegida en el select input (su fila va en negrita)
etiquetas <- function(d, indicador) {
  pct <- \(x) if_else(is.na(x), "s/d", scales::percent(x, accuracy = 0.1, decimal.mark = ","))

  base <- d |>
    st_drop_geometry() |>
    mutate(
      id    = row_number(),
      POB   = if_else(is.na(POB), "s/d", scales::number(POB, accuracy = 1, big.mark = ".", decimal.mark = ",")),
      IFS   = if_else(is.na(IFS), "sin dato", scales::number(IFS, accuracy = 0.01, decimal.mark = ",")),
      across(starts_with("p_"), pct)
    )

  # Una fila por polígono e indicador; las etiquetas salen de filtros$indicadores
  # para que coincidan con las del select input.
  filas <- base |>
    select(id, all_of(unname(filtros$indicadores))) |>
    pivot_longer(-id, names_to = "columna", values_to = "valor") |>
    mutate(
      etiqueta = names(filtros$indicadores)[match(columna, filtros$indicadores)],
      linea    = str_glue("{etiqueta}: {valor}"),
      linea    = if_else(columna == indicador, str_glue("<strong>{linea}</strong>"), linea),
      # el IFS va separado de sus componentes por una línea
      linea    = if_else(columna == "IFS", str_glue("{linea}<hr style='margin:4px 0'/>"),
                         str_glue("{linea}<br/>"))
    ) |>
    summarise(cuerpo = str_c(linea, collapse = "") |> str_remove("<br/>$"), .by = id)

  base |>
    left_join(filas, by = "id") |>
    mutate(
      texto = str_glue(
        "<strong>{nombre}</strong><br/>",
        "<span style='color:#666'>Población: {POB}</span>",
        "<hr style='margin:4px 0'/>",
        "{cuerpo}"
      )
    ) |>
    pull(texto) |>
    map(HTML)
}
