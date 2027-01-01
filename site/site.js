// The list on the front page can be ticked, like the app's.
{
  const list = document.getElementById('today');
  const boxes = [...list.querySelectorAll('input')];
  const hint = list.querySelector('.hint');
  const draw = () => {
    const done = boxes.filter((b) => b.checked).length;
    document.getElementById('count').textContent =
      done === boxes.length ? 'All done for today' : `${done} of ${boxes.length} done`;
    document.getElementById('bar').value = done;
  };
  list.addEventListener('change', () => {
    hint.textContent = 'That is the whole app, really.';
    draw();
  });
  draw(); // A reload may keep the ticks.
}
