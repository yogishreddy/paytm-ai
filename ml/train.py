"""Repeatable simulation benchmark. No real payments or user data."""
import json
from pathlib import Path

import numpy as np
from sklearn.ensemble import RandomForestClassifier
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import confusion_matrix, precision_recall_fscore_support

ROOT = Path(__file__).resolve().parents[1]
rng = np.random.default_rng(1930)
names = ['Amount (log)', 'Amount / usual (log)', 'First payment',
         'Unknown call', 'Sharing', 'Flagged link', 'Rapid payments', 'New device']


def sample(n):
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


def metrics(y, pred):
    p, r, f, _ = precision_recall_fscore_support(y, pred, average='binary', zero_division=0)
    tn, fp, fn, tp = confusion_matrix(y, pred).ravel().tolist()
    return dict(precision=p, recall=r, f1=f, fpr=fp/(tn+fp), matrix=[tn, fp, fn, tp])


x, y = sample(30000)
test, labels = sample(6000)
model = RandomForestClassifier(n_estimators=32, max_depth=7, min_samples_leaf=12,
                               random_state=42).fit(x, y)
prob = model.predict_proba(test)[:, 1]
trees = []
for estimator in model.estimators_:
    t = estimator.tree_
    trees.append([[int(t.feature[i]), round(t.threshold[i], 8),
                   int(t.children_left[i]), int(t.children_right[i]),
                   round(t.value[i, 0, 1] / t.value[i, 0].sum(), 9)]
                  for i in range(t.node_count)])

# Handwritten examples. Last two messages per class are reserved for a smoke test.
corpus = {
    'Digital arrest': [
        'cyber police digital arrest transfer verification money', 'CBI officer arrest warrant',
        'police money laundering aadhaar case', 'digital arrest video call police officer',
        'cyber crime department pay or face arrest', 'court warrant transfer to safe account',
        'police will arrest you', 'cyber officer says aadhaar involved in money laundering'],
    'Courier': [
        'parcel blocked pay customs', 'courier delivery fee link', 'fedex package seized',
        'illegal parcel customs charges', 'courier drugs in package', 'delivery address update parcel fee',
        'your parcel is stuck in customs', 'pay courier fee to release package'],
    'Fake buyer': [
        'scan qr to receive money', 'buyer enter pin to receive payment', 'olx buyer qr code',
        'accept collect request to receive', 'scan code for advance payment', 'upi pin to receive money',
        'buyer sent a qr for payment', 'scan qr to receive advance'],
    'Cashback': [
        'claim cashback reward link', 'lottery prize winner click', 'congratulations free gift voucher',
        'cashback expires claim now', 'reward points click link', 'won lottery pay processing fee',
        'click to claim your prize', 'cashback gift expires today'],
    'KYC': [
        'kyc expired bank blocked', 'update kyc now click link', 'bank otp unblock account',
        'verify pan or account suspended', 'kyc pending share otp', 'bank account frozen verify password',
        'bank needs kyc immediately', 'account blocked send otp'],
    'Investment': [
        'guaranteed investment profit', 'double money trading scheme', 'crypto daily returns',
        'investment guaranteed returns', 'trading group high profits', 'invest for daily income',
        'double investment today', 'guaranteed trading returns'],
    'Remote access': [
        'share screen now', 'install anydesk for support', 'enable screen sharing',
        'remote access app install', 'download teamviewer remote support', 'share screen for refund',
        'install remote app', 'support needs screen sharing'],
    'Routine': [
        'milk groceries shop', 'rent for apartment', 'thanks for lunch', 'electricity bill paid',
        'pay grocery store', 'monthly school fees', 'lunch at cafe', 'rent paid today']
}
train = [(s, k) for k, v in corpus.items() for s in v[:-2]]
hold = [(s, k) for k, v in corpus.items() for s in v[-2:]]
vec = TfidfVectorizer(token_pattern=r'[a-z0-9]+', ngram_range=(1, 2))
features = vec.fit_transform([s for s, _ in train])
clf = LogisticRegression(alpha=1/12).fit(features, [k for _, k in train])
hits = int(sum(clf.predict(vec.transform([s for s, _ in hold])) == [k for _, k in hold]))
nlp = dict(classes=clf.classes_.tolist(), terms=vec.get_feature_names_out().tolist(),
           idf=vec.idf_.tolist(), weights=clf.coef_.tolist(), bias=clf.intercept_.tolist(),
           hits=hits, size=len(hold))
result = dict(trees=trees, names=names, importance=model.feature_importances_.tolist(),
              metrics=metrics(labels, prob >= .5), train=len(x), test=len(test), nlp=nlp,
              checks=[[row.tolist(), prediction] for row, prediction in zip(test[:24], prob[:24])])
(ROOT / 'assets/model.json').write_text(json.dumps(result, separators=(',', ':')), encoding='utf8')
print(result['metrics'], 'NLP', hits, '/', len(hold))

