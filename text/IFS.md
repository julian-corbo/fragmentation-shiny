<ul class="nav nav-tabs mb-3" role="tablist">
<li class="nav-item" role="presentation"><button type="button" class="nav-link active" role="tab" data-bs-toggle="tab" data-bs-target="#ifs-1">Qué es</button></li>
<li class="nav-item" role="presentation"><button type="button" class="nav-link" role="tab" data-bs-toggle="tab" data-bs-target="#ifs-2">Componentes</button></li>
<li class="nav-item" role="presentation"><button type="button" class="nav-link" role="tab" data-bs-toggle="tab" data-bs-target="#ifs-3">Cómo se calcula</button></li>
<li class="nav-item" role="presentation"><button type="button" class="nav-link" role="tab" data-bs-toggle="tab" data-bs-target="#ifs-4">Cómo se interpreta</button></li>
<li class="nav-item" role="presentation"><button type="button" class="nav-link" role="tab" data-bs-toggle="tab" data-bs-target="#ifs-5">Para tener en cuenta</button></li>
<li class="nav-item" role="presentation"><button type="button" class="nav-link" role="tab" data-bs-toggle="tab" data-bs-target="#ifs-6">Referencias</button></li>
</ul>

<div class="tab-content">

<!-- PESTAÑA: Qué es -->
<div class="tab-pane active" id="ifs-1" role="tabpanel">

La *Fragmentación social* se define como la falta de integración o cohesión social, que dificulta sostener aspectos del capital social, como las normas, la confianza y la reciprocidad (Fagg et al. 2008). 

Esta se operacionaliza con el Índice de Fragmentación Social (IFS) propuesto por Congdon (2011) de acuerdo a dos dimensiones: movilidad residencial y estabilidad familiar.

</div>

<!-- PESTAÑA: Componentes -->
<div class="tab-pane" id="ifs-2" role="tabpanel">

<table class="table table-sm align-middle">
<thead class="table-light">
<tr><th>Dimensión</th><th>Componente</th><th>Qué mide</th></tr>
</thead>
<tbody>
<tr><td rowspan="2">Estabilidad familiar</td><td><strong>Sin pareja</strong></td><td>Porcentaje de personas de 18 o más años que no contaban con una relación conyugal o de pareja al interior del hogar.</td></tr>
<tr><td><strong>Hogares unipersonales</strong></td><td>Porcentaje de hogares conformados por una persona.</td></tr>
<tr class="border-top"><td rowspan="2">Movilidad residencial</td><td><strong>No propietarios</strong></td><td>Porcentaje de hogares ocupados por no propietarios de vivienda.</td></tr>
<tr><td><strong>Migrantes</strong></td><td>Porcentaje de población migrante: individuos mayores de 5 años de edad que 5 años antes de la realización del censo residían en otra localidad, otro departamento u otro país.</td></tr>
</tbody>
</table>

<p class="small text-muted">Los porcentajes de hogares se calculan sobre los hogares en viviendas particulares.</p>

</div>

<!-- PESTAÑA: Cómo se calcula -->
<div class="tab-pane" id="ifs-3" role="tabpanel">

1. Para cada unidad se calcula el porcentaje de cada componente.
2. Cada porcentaje se compara con el **promedio de todas las unidades del país del mismo nivel**: por ejemplo, una sección se compara con todas las secciones. La diferencia se expresa en **desvíos estándar**, la medida de cuánto varían normalmente las unidades entre sí. Ese número se llama **puntaje z**.
3. El IFS es la **suma aritmética de los cuatro puntajes z**:

<div class="bg-light border rounded px-3 mb-3">
$$\text{IFS} = z_{\text{sin pareja}} + z_{\text{unipersonales}} + z_{\text{no propietarios}} + z_{\text{migrantes}}$$
</div>

Los cuatro componentes pesan lo mismo en el índice.

Si se activa **Calcular IFS sobre lo filtrado**, el promedio y el desvío se calculan con las unidades que cumplen los filtros en lugar de todo el país. En ese caso, un IFS de 0 es el promedio del grupo filtrado.

</div>

<!-- PESTAÑA: Cómo se interpreta -->
<div class="tab-pane" id="ifs-4" role="tabpanel">

- <span class="badge text-bg-secondary">IFS = 0</span> la unidad está en el promedio del país.
- <span class="badge text-bg-danger">IFS positivo</span> más fragmentación que el promedio. Cuanto más alto, más lejos del promedio.
- <span class="badge text-bg-primary">IFS negativo</span> menos fragmentación que el promedio.

Por ejemplo, una sección con un IFS de 4 puede tenerlo porque los cuatro componentes están algo por encima del promedio o porque uno solo está muy por encima. El gráfico de componentes muestra cuál de los dos casos es.

</div>

<!-- PESTAÑA: Para tener en cuenta -->
<div class="tab-pane" id="ifs-5" role="tabpanel">

- **El IFS mide condiciones, no vínculos.** Indica dónde las características de la población hacen más difícil sostener lazos y normas compartidas, pero no mide directamente la confianza, el apoyo ni el control entre vecinos.
- **El IFS solo se compara dentro del mismo nivel.** Una sección con IFS 2 y un departamento con IFS 2 no son comparables, porque cada uno se mide contra el promedio de su nivel.
- **En el promedio, cada unidad pesa lo mismo**, sin importar cuánta gente vive en ella.
- **En unidades con poca población, los porcentajes varían mucho:** unos pocos hogares pueden mover bastante el valor. Conviene mirar la población antes de sacar conclusiones.

</div>

<!-- PESTAÑA: Referencias -->
<div class="tab-pane" id="ifs-6" role="tabpanel">

- Congdon, P. (2011). The Spatial Pattern of Suicide in the US in Relation to Deprivation, Fragmentation and Rurality. *Urban Studies*, *48*(10), 2101-2122. <https://doi.org/10.1177/0042098010380961>
- Fagg, J., Curtis, S., Stansfeld, S. A., Cattell, V., Tupuola, A.-M., & Arephin, M. (2008). Area social fragmentation, social support for individuals and psychosocial health in young adults: Evidence from a national survey in England. *Social Science & Medicine*, *66*(2), 242-254. <https://doi.org/10.1016/j.socscimed.2007.07.032>

</div>

</div>
