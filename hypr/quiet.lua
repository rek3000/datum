-- Silence first-run nags: the update news window and the donation prompt.
hl.config({
  ecosystem = {
    no_update_news  = true,
    no_donation_nag = true,
  },
})
