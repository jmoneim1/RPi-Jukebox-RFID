import logging
from subprocess import Popen as function_call
import os
import pathlib


class phoniebox_function_calls:
    def __init__(self):
        self.logger = logging.getLogger(__name__)

        base = str(pathlib.Path(__file__).parent.absolute())
        self.playout_control = os.path.abspath(os.path.join(base, "../../scripts/playout_controls.sh"))
        self.rfid_trigger = os.path.abspath(os.path.join(base, "../../scripts/rfid_trigger_play.sh"))

    def _playout(self, args):
        function_call("{command} {args}".format(command=self.playout_control, args=args), shell=True)

    def functionCallShutdown(self, *args):
        self._playout("-c=shutdown")

    def functionCallVolU(self, steps=None, *args):
        self._playout("-c=volumeup" if steps is None else "-c=volumeup -v={}".format(steps))

    def functionCallVolD(self, steps=None, *args):
        self._playout("-c=volumedown" if steps is None else "-c=volumedown -v={}".format(steps))

    def functionCallVol0(self, *args):
        self._playout("-c=mute")

    def functionCallPlayerNext(self, *args):
        self._playout("-c=playernext")

    def functionCallPlayerPrev(self, *args):
        self._playout("-c=playerprev")

    def functionCallPlayerPauseForce(self, *args):
        self._playout("-c=playerpauseforce")

    def functionCallPlayerPause(self, *args):
        self._playout("-c=playerpause")

    def functionCallToggleWifi(self, *args):
        self._playout("-c=togglewifi")

    def functionCallPlayerStop(self, *args):
        self._playout("-c=playerstop")

    def functionCallPlayerSeekFwd(self, seconds=None, *args):
        self._playout("-c=playerseek -v=+{}".format(10 if seconds is None else seconds))

    def functionCallPlayerSeekBack(self, seconds=None, *args):
        self._playout("-c=playerseek -v=-{}".format(10 if seconds is None else seconds))

    def functionCallPlayerSeekFarFwd(self, seconds=None, *args):
        self._playout("-c=playerseek -v=+{}".format(60 if seconds is None else seconds))

    def functionCallPlayerSeekFarBack(self, seconds=None, *args):
        self._playout("-c=playerseek -v=-{}".format(60 if seconds is None else seconds))

    def functionCallPlayerRandomTrack(self, *args):
        self._playout("-c=randomtrack")

    def functionCallPlayerRandomCard(self, *args):
        self._playout("-c=randomcard")

    def functionCallPlayerRandomFolder(self, *args):
        self._playout("-c=randomfolder")

    def functionCallTriggerPlayCardId(self, cardid, *args):
        function_call("{command} --cardid={value}".format(command=self.rfid_trigger, value=cardid), shell=True)

    def functionCallTriggerPlayFolder(self, folder, *args):
        function_call("{command} --dir={value}".format(command=self.rfid_trigger, value=folder), shell=True)
