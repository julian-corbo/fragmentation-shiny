# =============================================================================
# PRE-PROCESAMIENTO
# =============================================================================

library(tidyverse)
library(sf)
################################################################################

rutas <- list(
  personas  = "data/raw/censo/2023/personas_ext_05_2026.csv",
  viviendas = "data/raw/censo/2023/viviendas_ext_05_2026.csv",
  geo       = "data/geo/",
  outdir    = "data/processed/"
)

raw_censo <- readr::read_csv(rutas$personas) 

# crs <- 32721

# ifs_componentes <- c("estado_civil", "unipersonal", "propiedad", "migrantes")


REG_DPTO <- list(
  Metropolitana = c(
    "01" = "Montevideo",
    "03" = "Canelones",
    "16" = "San José"
  ),
  Litoral       = c(
    "02" = "Artigas",
    "05" = "Colonia",
    "11" = "Paysandú",
    "12" = "Río Negro",
    "15" = "Salto",
    "17" = "Soriano"
  ),
  Norte         = c(
    "04" = "Cerro Largo",
    "13" = "Rivera",
    "18" = "Tacuarembó"
  ),
  Centro        = c(
    "06" = "Durazno",
    "07" = "Flores",
    "08" = "Florida",
    "09" = "Lavalleja"
  ),
  Este          = c(
    "10" = "Maldonado",
    "14" = "Rocha",
    "19" = "Treinta y Tres"
  )
) |>
  enframe(name = "REGION", value = "NOMBDEPTO") |>
  unnest_longer(NOMBDEPTO, indices_to = "DPTO") |>
  arrange(DPTO) |>
  select(DPTO, NOMBDEPTO, REGION)

censo <- raw_censo |> 
  left_join(REG_DPTO, by = c("DEPARTAMENTO" = "DPTO")) |> 
  rename(
    DEPTO = DEPARTAMENTO,
    SECC = SECCION,
    SEG = SEGMENTO
  )
  # select(PERID, HOGID, VIVID, NOMBDEPTO, REGION, DEPTO = DEPARTAMENTO, SECC = SECCION, SEG = SEGMENTO, PERNA01, PEREC04, PERMI05, PERMI05_1, HOGTE01, HOGPR01, W)

BASE_PER <- censo |>
  summarise(
    POB      = sum(W, na.rm = TRUE),
    estado_civil   = sum(W * (PERNA01 >= 18 & PEREC04 %in% c(1, 2, 4, 5, 6, 7)), na.rm = TRUE),
    POB18   = sum(W * (PERNA01 >= 18), na.rm = TRUE),
    migrantes  = sum(W * (PERNA01 > 5 & PERMI05 == 2 & PERMI05_1 > 5), na.rm = TRUE),
    POB05  = sum(W * (PERNA01 > 5), na.rm = TRUE),
    .by = c(REGION, DEPTO, SECC, SEG)
  )


BASE_HOG <- censo |>
  drop_na(ID_HOGAR) |>
  distinct(ID_HOGAR, .keep_all = TRUE) |>
  filter(VIVVO00 == 1) |>                                  # solo viviendas particulares
  summarise(
    HOGARES         = sum(W),
    no_propietarios = sum(W * (HOGTE01 %in% c(3, 4))),
    HOG_TENENCIA    = sum(W * (HOGTE01 %in% 1:4)),         # excluye 7777/8888/9898
    unipersonal     = sum(W * (HOGPR01 == 1)),
    .by = c(REGION, DEPTO, SECC, SEG)
  )

BASE <- BASE_PER |>
  left_join(BASE_HOG, by = c("REGION", "DEPTO", "SECC", "SEG"))

niveles <- list(
  "Región"       = c("REGION"),
  "Departamento" = c("REGION", "DEPTO"),
  "Sección"      = c("REGION", "DEPTO", "SECC"),
  "Segmento"     = c("REGION", "DEPTO", "SECC", "SEG")
)

indicadores <- niveles |>
  map(\(g)
    BASE |>
      summarise(across(where(is.numeric), \(x) sum(x, na.rm = TRUE)), .by = all_of(g)) |>
      mutate(
        p_estado_civil       = estado_civil / POB18,
        p_migrantes          = migrantes / POB05,
        p_no_propietarios    = no_propietarios / HOG_TENENCIA,
        p_unipersonal        = unipersonal / HOGARES,

        z_estado_civil       = scale(p_estado_civil)[,1],
        z_migrantes          = scale(p_migrantes)[,1],
        z_no_propietarios    = scale(p_no_propietarios)[,1],
        z_unipersonal        = scale(p_unipersonal)[,1],

        IFS = z_estado_civil + z_migrantes + z_no_propietarios + z_unipersonal
      )
  )


depto_geo <- read_sf(file.path(rutas$geo, "depto_23_pg.gpkg")) |>
  summarise(geom = st_union(geom), .by = DEPTO) |>
  inner_join(REG_DPTO |> select(DEPTO = DPTO, REGION), by = "DEPTO")

geos <- list(
  "Región"       = depto_geo |> summarise(geometry = st_union(geom), .by = REGION),
  "Departamento" = depto_geo |> select(DEPTO),
  "Sección"      = read_sf(file.path(rutas$geo, "sc_23_pg.gpkg")) |> select(DEPTO, SECC),
  "Segmento"     = read_sf(file.path(rutas$geo, "sg_23_pg.gpkg")) |> select(DEPTO, SECC, SEG)
)

indicadores_geo <- map2(geos, indicadores, \(geo, ind)
  geo |> left_join(ind, by = intersect(names(geo), names(ind)))
)

dir.create(rutas$outdir, recursive = TRUE, showWarnings = FALSE)
saveRDS(indicadores_geo, file.path(rutas$outdir, "indicadores.rds"))
saveRDS(REG_DPTO, file.path(rutas$outdir, "departamentos.rds"))

