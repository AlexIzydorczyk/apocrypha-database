class ManuscriptUrl < ApplicationRecord
  belongs_to :manuscript

  # Button names for links to well-known sites, matched on the end of the link's host name
  # (so "portail.biblissima.fr" and "iiif.biblissima.fr" are both Biblissima).
  SITE_NAMES = {
    "e-codices.unifr.ch" => "e-codices",
    "e-codices.ch" => "e-codices",
    "e-manuscripta.ch" => "e-manuscripta",
    "manuscriptorium.com" => "Manuscriptorium",
    "biblissima.fr" => "Biblissima",
    "gallica.bnf.fr" => "Gallica",
    "archivesetmanuscrits.bnf.fr" => "BnF Archives et manuscrits",
    "ccfr.bnf.fr" => "CCFr",
    "bvmm.irht.cnrs.fr" => "BVMM",
    "jonas.irht.cnrs.fr" => "Jonas",
    "mirabileweb.it" => "Mirabile",
    "manus.iccu.sbn.it" => "Manus Online",
    "internetculturale.it" => "Internet Culturale",
    "digi.vatlib.it" => "DigiVatLib",
    "pares.mcu.es" => "PARES",
    "pares.cultura.gob.es" => "PARES",
    "bdh.bne.es" => "Biblioteca Digital Hispánica",
    "parker.stanford.edu" => "Parker Library on the Web",
    "digital.bodleian.ox.ac.uk" => "Digital Bodleian",
    "bl.uk" => "British Library",
    "manuscripta-mediaevalia.de" => "Manuscripta Mediaevalia",
    "handschriftenportal.de" => "Handschriftenportal",
    "digitale-sammlungen.de" => "Digitale Sammlungen",
    "manuscripta.at" => "manuscripta.at",
    "polona.pl" => "Polona",
    "manuscriptorium.cz" => "Manuscriptorium",
    "hyperfontes.cms.flu.cas.cz" => "Hyperfontes",
  }.freeze

  # A link the form left without a name gets the site's name (or its host name)
  before_save { self.label = self.class.site_name(url) if label.blank? }

  def to_ary
    [self]
  end

  # The name on the link's button
  def display_label
    label.presence || self.class.site_name(url).presence || url
  end

  def self.site_name(url)
    url = url.to_s.strip
    host = (URI.parse(url).host rescue nil) || url[%r{\A[a-z]+://([^/\s?#]+)}i, 1]
    return "" if host.blank?
    host = host.downcase.delete_prefix("www.")
    SITE_NAMES.each { |domain, name| return name if host == domain || host.end_with?(".#{domain}") }
    host
  end
end
