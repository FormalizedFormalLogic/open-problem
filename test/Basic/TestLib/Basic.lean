module

public import TestDep
import OpenProblem

@[expose] public section

namespace TestLib

/-- Not an open problem. -/
def notOpen : Prop := True

/--
Is every even number from `4` on a sum of two numbers
satisfying `P`?

- [Gol42]
- [HL23, §1, Conjecture A]
-/
open_problem goldbach (P : Nat → Prop) :=
  ∀ n, 4 ≤ n → n % 2 = 0 →
    ∃ p q, P p ∧ P q ∧ n = p + q

/-- Are there infinitely many of them? -/
open_problem infinitude := ∀ n : Nat, ∃ p, n < p

/-- A result may take an open problem as a hypothesis. -/
theorem exists_gt_zero (h : infinitude) : ∃ p, 0 < p := h 0

end TestLib
