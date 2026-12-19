# Visualizador de Fragmentación Social en Uruguay

Aplicación Shiny para explorar en un mapa la distribución territorial de la fragmentación social en Uruguay, a partir de datos del Censo 2023 (INE).

## Qué hace la app

- **Mapa interactivo** del Índice de Fragmentación Social (IFS) o de cualquiera de sus cuatro componentes.
- **Cuatro niveles de agregación:** región, departamento, sección censal y segmento censal.
- **Filtros** por región y departamento, con la opción de calcular el IFS comparando solo las unidades filtradas.
- **Ranking** de las unidades según el indicador elegido.
- **Gráfico de componentes**, que muestra qué explica el IFS de la unidad seleccionada en el mapa o en el ranking.

## Qué es la fragmentación social

La fragmentación social es la falta de integración o cohesión social, que dificulta sostener aspectos del capital social como las normas, la confianza y la reciprocidad (Fagg et al., 2008). La app la mide con el índice propuesto por Congdon (2011), que considera dos dimensiones:

| Dimensión | Componente | Qué mide |
|---|---|---|
| Estabilidad familiar | Sin pareja | Porcentaje de adultos solteros, divorciados, separados legalmente o viudos |
| Estabilidad familiar | Hogares unipersonales | Porcentaje de hogares conformados por una persona |
| Movilidad residencial | No propietarios | Porcentaje de hogares ocupados por no propietarios de la vivienda |
| Movilidad residencial | Migrantes | Porcentaje de personas mayores de 5 años que 5 años antes del censo residían en otra localidad, departamento o país |

### Cálculo e interpretación

Cada porcentaje se convierte en un puntaje z, que indica a cuántos desvíos estándar está la unidad del promedio de su nivel. El IFS es la suma de los cuatro puntajes:

$$IFS = z_{sin\ pareja} + z_{unipersonales} + z_{no\ propietarios} + z_{migrantes}$$

- **IFS = 0:** la unidad está en el promedio.
- **IFS positivo:** más fragmentación que el promedio.
- **IFS negativo:** menos fragmentación que el promedio.

El IFS solo se puede comparar entre unidades del mismo nivel. En unidades con poca población los porcentajes varían mucho, por lo que conviene interpretarlos con cautela.

## Reactividad

Los cambios en los filtros no llegan al mapa hasta que se presiona un botón. La selección de una unidad sigue un camino propio, a través de `seleccionado()`.

```mermaid
flowchart TD
  reg["Región"] -->|"actualiza opciones"| dep["Departamento"]
  otros["Indicador, switch<br/>y nivel"]
  reg --> apl
  dep --> apl
  otros --> apl
  apl(["Botón Aplicar"]) --> A
  res(["Botón Restablecer"]) --> A

  A{{"aplicados()"}} --> D("datos()")
  D --> T("tabla_ranking()")
  D --> mapa[/"Mapa"/]
  T --> tabla[/"Tabla"/]

  mapa --> cm(["Clic en un polígono"])
  tabla --> ct(["Clic en una fila"])
  cm --> Sel{{"seleccionado()"}}
  ct --> Sel
  A -.->|"borra"| Sel

  Sel --> borde[/"Borde en el mapa"/]
  Sel --> fila[/"Fila resaltada"/]
  Sel --> comp[/"Gráfico de<br/>componentes"/]

  classDef entrada fill:#f3eefa,stroke:#9D4EDD,color:#2E0A4E
  classDef evento fill:#ffffff,stroke:#5A189A,color:#2E0A4E
  classDef valor fill:#5A189A,stroke:#5A189A,color:#ffffff
  classDef calculo fill:#E0CFF5,stroke:#5A189A,color:#2E0A4E
  classDef salida fill:#efefef,stroke:#6c757d,color:#222222
  class reg,dep,otros entrada
  class apl,res,cm,ct evento
  class A,Sel valor
  class D,T calculo
  class mapa,tabla,borde,fila,comp salida
```

- **Hexágonos:** `reactiveVal()`, guardan un valor.
- **Rectángulos violetas con borde redondeado:** `reactive()`, calculan un valor a partir de otros.
- **Óvalos:** acciones del usuario, detectadas con `observeEvent()`.
- **Formas grises:** lo que se muestra en pantalla.
- **Línea punteada:** al aplicar o restablecer los filtros se borra la selección.

## Cómo ejecutarla

Instalar los paquetes necesarios:

```r
install.packages(c(
  "shiny", "bslib", "plotly", "DT", "leaflet",
  "markdown", "tidyverse", "sf", "scales", "shinyWidgets"
))
```

Y, desde la carpeta del proyecto:

```r
shiny::runApp()
```

Los datos procesados están incluidos en el repositorio, por lo que no hace falta descargar el censo para usar la app.

## Estructura

| Ruta | Contenido |
|---|---|
| `app.R` | Interfaz y server |
| `R/functions.R` | Paleta de colores, leyenda y etiquetas del mapa |
| `R/IFS.R` | Procesamiento del censo y cálculo del IFS |
| `data/processed/` | Datos que usa la app |
| `data/geo/` | Capas geográficas |
| `text/` | Textos de las ventanas de ayuda |

Para volver a generar los datos con `R/IFS.R` se necesitan los microdatos del Censo 2023 en `data/raw/`, que no se incluyen por su tamaño.

## Referencias

- Congdon, P. (2011). The Spatial Pattern of Suicide in the US in Relation to Deprivation, Fragmentation and Rurality. *Urban Studies*, *48*(10), 2101-2122. <https://doi.org/10.1177/0042098010380961>
- Fagg, J., Curtis, S., Stansfeld, S. A., Cattell, V., Tupuola, A.-M., & Arephin, M. (2008). Area social fragmentation, social support for individuals and psychosocial health in young adults: Evidence from a national survey in England. *Social Science & Medicine*, *66*(2), 242-254. <https://doi.org/10.1016/j.socscimed.2007.07.032>
