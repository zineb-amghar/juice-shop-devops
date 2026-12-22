\# Security Gate â€” Projet DevSecOps OWASP Juice Shop



\## 1. PrÃ©sentation



Le Security Gate est un contrÃ´le automatisÃ© de sÃ©curitÃ© qui analyse les rÃ©sultats de trois outils :



\- \*\*Gitleaks\*\* : dÃ©tection des secrets exposÃ©s dans le code source.

\- \*\*Semgrep\*\* : analyse statique du code source (SAST).

\- \*\*npm audit\*\* : identification des vulnÃ©rabilitÃ©s des dÃ©pendances Node.js.



Son objectif est de dÃ©tecter les nouvelles anomalies et de contrÃ´ler leur Ã©volution avant de poursuivre le pipeline CI/CD.



Le projet OWASP Juice Shop Ã©tant volontairement vulnÃ©rable, le Security Gate utilise une baseline pour distinguer les rÃ©sultats dÃ©jÃ  identifiÃ©s des nouvelles dÃ©tections.



\## 2. Fonctionnement



Le script `security-gate.py` reÃ§oit quatre fichiers :



\- Le rapport JSON de Gitleaks.

\- Le rapport JSON de Semgrep.

\- Le rapport JSON de npm audit.

\- Le fichier `security-gate-baseline.json`.



Il compare les rÃ©sultats actuels avec les Ã©lÃ©ments enregistrÃ©s dans la baseline.



\## 3. CritÃ¨res du Security Gate



\### 3.1 Gitleaks



\- Les fingerprints dÃ©jÃ  prÃ©sents dans la baseline sont considÃ©rÃ©s comme des dÃ©tections connues pour la comparaison.

\- Tout nouveau fingerprint entraÃ®ne un rÃ©sultat FAILURE.



\### 3.2 Semgrep



\- Les rÃ©sultats sont identifiÃ©s par la combinaison `check\_id|path`.

\- Les findings dÃ©jÃ  prÃ©sents dans la baseline sont considÃ©rÃ©s comme connus pour la comparaison.

\- Tout nouveau finding entraÃ®ne un rÃ©sultat FAILURE.



\### 3.3 npm audit



Les vulnÃ©rabilitÃ©s sont comparÃ©es Ã  partir de leur identifiant d'advisory (`source`).



\- Nouvel advisory de sÃ©vÃ©ritÃ© Critical ou High : FAILURE.

\- Augmentation de sÃ©vÃ©ritÃ© d'un advisory existant : FAILURE.

\- Nouvel advisory de sÃ©vÃ©ritÃ© Moderate ou Low : WARNING.

\- Advisory dÃ©jÃ  prÃ©sent sans augmentation de sÃ©vÃ©ritÃ© : acceptÃ© par la comparaison.



La prÃ©sence d'un advisory dans la baseline ne signifie pas que la vulnÃ©rabilitÃ© est corrigÃ©e ou qu'elle est sans risque.



\### 3.4 Validation des fichiers



Le script retourne FAILURE si un rapport est absent, illisible, mal formÃ© ou possÃ¨de une structure invalide.



\## 4. RÃ©sultats possibles



| RÃ©sultat | Code de sortie | Signification |

|---|---:|---|

| SUCCESS | 0 | Aucun nouveau problÃ¨me bloquant dÃ©tectÃ© |

| FAILURE | 1 | Au moins un critÃ¨re bloquant n'est pas respectÃ© |



Le code de sortie permet Ã  Jenkins ou GitHub Actions de dÃ©cider si le pipeline peut continuer.



\## 5. ExÃ©cution



Depuis la racine du projet :



```powershell

py .\\security-gate.py --gitleaks .\\gitleaks-current-report.json --semgrep .\\semgrep-report.json --npm-audit .\\npm-audit-final.json --baseline .\\security-gate-baseline.json

```



\## 6. Tests effectuÃ©s



\### Test SUCCESS



Les rapports rÃ©els ont Ã©tÃ© analysÃ©s avec la baseline initiale.



RÃ©sultats observÃ©s :



\- Gitleaks : 74 fingerprints uniques.

\- Semgrep : 5 findings.

\- npm audit : 74 advisory IDs.



RÃ©sultat : `SUCCESS`



Code de sortie vÃ©rifiÃ© : `0`.



\### Test FAILURE



Un rapport Gitleaks de test a Ã©tÃ© crÃ©Ã© avec un fingerprint synthÃ©tique supplÃ©mentaire :



`SYNTHETIC-TEST-FINGERPRINT-0001`



Le rapport de test a Ã©tÃ© analysÃ© avec les autres rapports rÃ©els et la baseline.



RÃ©sultat observÃ© :



`1 new Gitleaks fingerprint(s)`



RÃ©sultat final : `FAILURE`



Code de sortie vÃ©rifiÃ© : `1`.



Ce test utilise une donnÃ©e synthÃ©tique et ne reprÃ©sente pas un secret rÃ©el.



\## 7. Ã‰tat et limites de la baseline



Le fichier `security-gate-baseline.json` contient les identifiants des dÃ©tections observÃ©es lors de l'analyse initiale.



Son statut actuel est :



`INITIAL\_UNREVIEWED`



Cela signifie que les rÃ©sultats enregistrÃ©s n'ont pas encore tous fait l'objet d'une validation de sÃ©curitÃ©.



La baseline sert uniquement Ã  identifier les nouvelles dÃ©tections. Elle ne constitue pas une preuve de correction, de faux positif ou d'acceptation du risque.



Toute mise Ã  jour de la baseline doit Ãªtre prÃ©cÃ©dÃ©e d'une analyse et d'une justification.



\## 8. IntÃ©gration CI/CD



Le script est conÃ§u pour Ãªtre appelÃ© depuis un pipeline CI/CD.



L'intÃ©gration dans Jenkins et GitHub Actions sera rÃ©alisÃ©e dans le cadre du travail du membre responsable de la pipeline.



Le pipeline doit notamment :



1\. GÃ©nÃ©rer les rapports JSON des trois outils.

2\. ExÃ©cuter `security-gate.py` avec les chemins des rapports et de la baseline.

3\. VÃ©rifier le code de sortie.

4\. ArrÃªter le pipeline si le rÃ©sultat est FAILURE.



\## 9. Fichiers principaux



\- `security-gate.py` : script principal du Security Gate.

\- `security-gate-baseline.json` : baseline de comparaison.

\- `security-gate-tests/` : rapports synthÃ©tiques utilisÃ©s pour les tests.

\- `README-security-gate.md` : documentation du fonctionnement et des critÃ¨res.
