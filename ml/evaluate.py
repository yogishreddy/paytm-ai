"""Replay the shipped parameters on the seeded holdout without rewriting assets."""
import json
from pathlib import Path
import re

import numpy as np
from simulation import sample

root = Path(__file__).resolve().parents[1]
data = json.loads((root / 'assets/model.json').read_text())
rng = np.random.default_rng(1930)
sample(rng, data['train'])
rows, labels = sample(rng, data['test'])
nlp = data['nlp']


def classify(text):
    words = re.findall('[a-z0-9]+', text.lower())
    terms = words + [a + ' ' + b for a, b in zip(words, words[1:])]
    v = np.array([terms.count(t) for t in nlp['terms']]) * nlp['idf']
    norm = np.linalg.norm(v)
    if not norm:
        return 'Unknown'
    scores = np.array(nlp['weights']) @ (v / norm) + nlp['bias']
    if np.exp(scores - scores.max()).sum() > 2.5:
        return 'Unknown'
    return nlp['classes'][scores.argmax()]


def score(row, text):
    total = 0
    for tree in data['trees']:
        node = tree[0]
        while node[0] != -2:
            node = tree[node[2] if row[node[0]] <= node[1] else node[3]]
        total += node[4]
    forest = total / len(data['trees'])
    amount, ratio, fresh, call, sharing, link, _, _ = row
    large = fresh and amount >= np.log1p(2000)
    final = max(int(forest * 100 + .5),
                95 if sharing == 1 else 0,
                70 if link == 1 or (large and call == 1) else 0,
                45 if large and ratio >= np.log1p(8) else 0,
                40 if re.search(r'(?:https?|upi)://\S+', text, re.I) else 0,
                75 if classify(text) not in ('Unknown', 'Routine') else 0)
    return forest >= .5, final >= 40, sharing == 1


def matrix(pred):
    return np.bincount(labels * 2 + pred, minlength=4).tolist()


# The transaction generator has no paired texts. Use an explicit stress mix
# independent of the label alongside the original no-message benchmark.
for name, messages in [('No message', ['']),
                       ('Stress mix', [''] * 17 + ['milk groceries shop',
                                                    'pay customs parcel blocked',
                                                    'upi://pay?pa=shop@demo'])]:
    results = np.array([score(row, messages[i % len(messages)])
                        for i, row in enumerate(rows)])
    assert matrix(results[:, 0]) == data['metrics']['matrix']
    tn, fp, fn, tp = matrix(results[:, 1])
    print(name, [tn, fp, fn, tp], f'interrupted {fp/(fp+tn):.2%} of routine, '
          f'{tp/(tp+fn):.2%} of fraud, holds {results[:, 2].sum()}')
