import numpy as np


def sample(rng, n):
    # Sample latent class first, then overlapping observations conditional on class.
    y = rng.binomial(1, .22, n)
    usual = np.maximum(1, rng.lognormal(7, .9, n).round())
    amount = np.maximum(1, (usual * rng.lognormal(1.65*y, 1.05, n)).round())

    def flag(low, high):
        return rng.binomial(1, np.where(y, high, low))

    devices = np.array([flag(.09, .58), flag(.012, .28), flag(.025, .46)]).T
    devices[rng.random(n) < .25] = -1  # all device observations unavailable
    x = np.column_stack([np.log1p(amount), np.log1p(amount/ usual), flag(.22, .84),
                         devices, flag(.07, .32), flag(.03, .21)])
    return x, y
