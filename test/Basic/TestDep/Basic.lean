module

import OpenProblem

@[expose] public section

namespace TestDep

/-- Is there an odd perfect number? -/
open_problem exists_odd_perfect := ∃ n : Nat, n % 2 = 1 ∧ 0 < n

end TestDep
