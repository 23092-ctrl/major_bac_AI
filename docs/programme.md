# Math syllabus covered by the engine (7AS, Séries C and D)

The chapters follow the official 7AS math textbooks of the Institut Pédagogique National
(IPN, edition 2024–2025, published on [koutoubi.mr](https://koutoubi.mr/secondaire2/7eme/)).
The textbooks were only read to check coverage: none of their text or exercises is in this
repository or in the training data.

## Série C (15 chapters)

| # | IPN chapter | Engine commands | Status |
|---|---|---|---|
| 1 | Systèmes linéaires et matrices | `system`, `matrix det/inv/mul/pow/eigen/solve` | done |
| 2 | Arithmétique | `gcd`, `bezout`, `dioph`, `powmod`, `congr`, `factor` | done |
| 3 | Nombres complexes 1 | `complex` (forms, modulus, argument), `solvec` (degree 2 with complex coefficients, zⁿ = a) | done |
| 4 | Nombres complexes 2 | `transform` (z ↦ az + b) | done (loci of points: tutor) |
| 5 | Généralités sur les fonctions | `limit`, `derive`, `tangent`, `study`, `solve` (equations and inequalities) | done |
| 6 | Fonctions logarithme et exponentielle | `study`, `solve` (X = eˣ, X = ln x), `limit` (comparative growth) | done |
| 7 | Calcul intégral | `primitive`, `integral`, `area`, `mean` | done |
| 8 | Équations différentielles | `ode` (y' = ay + b, y'' + ay' + by = 0, initial conditions) | done |
| 9 | Calcul vectoriel 1 | `bary`, `locus`, `vectors` | done |
| 10 | Calcul vectoriel 2 | `plane`, `distance`, `inter` (line ∩ plane) | done |
| 11 | Transformations 1 | `transform`, `affine` | done |
| 12 | Transformations 2 | `affine` (similarities, reflections, glide reflections) | done |
| 13 | Courbes paramétrées | `param` (joint variation table, tangents, velocity) | done |
| 14 | Coniques | `conic` (circle, ellipse, hyperbola, parabola and their elements) | done (rotated axes: no) |
| 15 | Probabilités et échantillonnage | `comb`, `binom`, `law`, `bayes`, `fluct`, `confidence` | done |

## Série D (8 chapters)

| # | IPN chapter | Engine commands | Status |
|---|---|---|---|
| 1 | Nombres complexes | `complex`, `solvec`, `transform` | done |
| 2 | Limite, continuité et dérivation | `limit`, `derive`, `tangent` | done |
| 3 | Étude de fonctions | `study` | done |
| 4 | Fonctions logarithme et exponentielle | `study`, `solve`, `limit` | done |
| 5 | Suites numériques | `sequence`, `recur`, `sum` | done |
| 6 | Calcul intégral | `primitive`, `integral`, `area`, `mean` | done |
| 7 | Équations différentielles | `ode` | done |
| 8 | Probabilités et échantillonnage | `comb`, `binom`, `law`, `bayes`, `fluct`, `confidence` | done |

Also available: `regress` (two-variable statistics), `line`, `lines`, `dline` (analytic
geometry of the plane).

Every result is checked numerically (✓) before it is shown. Proofs (induction, "show that"),
geometric constructions and word problems are for the tutor, which calls these commands.
