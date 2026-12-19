#!/usr/bin/env python3
# RC522 RFID reader (SPI).
# Reader().readCard() waits for a card and returns its ID as a string.

import logging

logger = logging.getLogger(__name__)


class Reader(object):
    def __init__(self):
        import pirc522
        self.device = pirc522.RFID()

    def readCard(self):
        self.device.wait_for_tag()
        uid = self.device.read_id(as_number=True)
        if not uid:
            logger.debug("No Device ID found.")
            return None
        card_id = str(uid)
        logger.info("Card detected: %s", card_id)
        return card_id
