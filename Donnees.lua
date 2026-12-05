-- Handshake, la base : les données dont les contrats ont besoin (fenêtres, montants, noms d'objets : le socle).
-- Aucune donnée relevée n'est sauvegardée ici (ADR 0002 de l'atelier) : elles se lisent par les questions du socle Azeroth
-- Commune (requis, ADR 0005 de l'atelier), et poser une question y souscrit : BaseDesRecettes (vérifier les besoins d'un
-- contrat), Personnages et Metiers (ce que mes persos savent fabriquer, pour les Annonces lues : Annonce.lua), PrixAchat et
-- EtatHV (caution, estimation : Contrat.lua), Objet, NomObjet et TrouverObjet (noms). L'arbre et ses données (sacs,
-- métiers des persos) sont à Composants. HandshakeDB ne garde que les données propres de Handshake : commandes, contrats,
-- réglages.
local _, ns = ...

local lib = AzerothCommune

---------------------------------------------------------------------------------------------------
-- Accès aux données (par les questions du socle)
-- Recettes : la base des recettes du socle (AzerothCommune#48), lecture seule : celles relevées dans les fenêtres de métier,
-- puis sa réserve extraite du client pour les objets qu'aucune recette vue ne fabrique (les métiers que tu n'as pas). Chaque
-- recette porte, quand la réserve la connaît, la compétence pour l'apprendre (level), d'après la règle du décalage
-- (AzerothCommune#81). Les noms des objets des recettes vues, le socle les demande lui-même au serveur.
function ns.recipes() return lib.BaseDesRecettes() or {} end
-- Ce que mes persos savent fabriquer, d'après leurs métiers (Metiers du socle) : { [itemID] = true } (les objets produits
-- par leurs recettes connues), { [sort] = true } (les clés de recette qui sont un ID de sort : un lien de recette s'y lit) et
-- { [métier] = true } (les métiers qu'ils ont, nommés comme le socle les nomme : « Forge », « Travail du cuir »…).
function ns.jeSaisFabriquer()
  local base, objets, sorts, mesMetiers = ns.recipes(), {}, {}, {}
  for _, p in ipairs(lib.Personnages()) do
    for nom, m in pairs(lib.Metiers(p.guid) or {}) do
      mesMetiers[nom] = true
      for k in pairs(m.connues or {}) do
        local r = base[k]
        if r and r.output then objets[r.output] = true end
        if type(k) == "number" then sorts[k] = true end
      end
    end
  end
  return objets, sorts, mesMetiers
end
-- Le nom complet « Prénom Nom » d'un destinataire (un « -Royaume » retiré, lib.Destinataire), nil s'il n'y a qu'un
-- prénom : le serveur refuse un chuchotement au prénom seul (LibCommune#35). Aucun nom de famille n'est deviné.
function ns.nomComplet(nom)
  nom = lib.Destinataire(nom)
  return type(nom) == "string" and nom:match("^%S+ %S+$") or nil
end

---------------------------------------------------------------------------------------------------
-- Montants, noms d'objets, fenêtres : ceux du socle. Un nom d'objet qui lui manque, le socle le demande au serveur et le
-- retient pour la session.
ns.money, ns.moneyShort, ns.moneySigned, ns.newWindow = lib.Argent, lib.ArgentCourt, lib.ArgentSigne, lib.Fenetre
function ns.itemLabel(id) return lib.NomObjet(id) end
function ns.findItem(text) return lib.TrouverObjet(text) end
-- La barre de recherche de la commande à la main est celle du socle (AzerothCommune.RechercheObjets, #60) : objets vus et
-- objets fabriqués de la base des recettes (sa question, ChercherObjets, y souscrit).

---------------------------------------------------------------------------------------------------
-- Les données relevées ne se sauvegardent plus ici (ADR 0002 de l'atelier) : on purge celles d'un Handshake d'avant
-- (recettes, sacs et banque des persos, noms d'objets, HV). Les données propres restent.
local RELEVES = { "recipes", "chars", "items", "market" }
function ns.purgerAnciensReleves()
  for _, k in ipairs(RELEVES) do HandshakeDB[k] = nil end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, a1)
  if a1 ~= "Handshake" then return end
  HandshakeDB = HandshakeDB or {}
  ns.purgerAnciensReleves()
end)
